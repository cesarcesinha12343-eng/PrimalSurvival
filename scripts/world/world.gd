class_name World
extends Node3D
## Mundo de jogo (jogador único): relógio, clima, registros de criaturas por zona, sobrevivência, fabricação, construção, contêineres, sobreviventes (bots) e salvamento.

signal toast(text: String, kind: String)
signal loading(p: float, text: String)
signal player_died
signal container_opened(cid: int)
signal stats_changed
signal inventory_changed
signal levelled_up
signal creature_panel(c: Creature)
signal name_request(c: Creature)
signal station_used(kind: String)
signal map_requested
signal talk_request(bot_id: int)
signal npc_speech(bot_id: int, who: String, text: String)

const DAY_SECONDS := 1200.0
const ZONE_CAP := {"LITORAL": 44, "CAMPO": 60, "SEQUOIA": 24, "PANTANO": 32, "MONTANHA": 32, "NEVE": 36, "CAVERNA": 10, "PICOS": 10, "VULCAO": 20, "CAVERNA_TEK": 6}
var gen: WorldGen
var terrain: Terrain
var field: ResourceField
var sky: WorldSky
var player: Player
var pd: PlayerData
var caves: Caves
var bots: BotManager
var rng := RandomNumberGenerator.new()
var creatures := {}
var recs := {}
var structures := {}
var containers := {}
var queue: Array = []
var seed_ := 1
var slot := "mundo1"
var tod := 8.0
var day := 1
var weather := 0
var play_time := 0.0
var spawn_pos := Vector3.ZERO
var ready_to_play := false
var dead := false
var target := {}
var build_type := ""
var build_yaw := 0.0
var build_ok := false
var build_why := ""
var showcase := false
var obelisk_pos := Vector3.ZERO
var valguero_scenery: ValgueroScenery
var ice_basalt: IceBasaltScenery
var fjordur_scenery: Node3D
var island_props: Array = []   # obeliscos e arcos: só aparecem na ilha do jogador
var obelisks: Array = []   # [ilha, cor, posição] dos 12 obeliscos (3 por ilha)
var focus := Vector3.ZERO
var spy_on := false
var blind_t := 0.0
var venom_t := 0.0
var edges := {}
var roofs := {}
var landmarks: Array = []
var _next_cid := 1
var _next_sid := 1
var _next_rid := 1
var _creature_root: Node3D
const FOG_CELL := 40.0
var fog := PackedByteArray()   # neblina do mapa: 1 = quadradinho já descoberto (salvo no jogo)
var _col_t := 0.0
var _stream_pos := Vector3(-99999, 0, -99999)
var unlocked_islands := {"The Island": true}   # ilhas já visitadas (as outras aparecem amarelas no mapa)
var _isl_t := 0.0
var _struct_root: Node3D
var _cont_root: Node3D
var _ghost: Node3D
var _tgt_t := 0.0
var _stream_t := 0.0
var _sky_t := 0.0
var _surv_t := 0.0
var _respawn_t := 0.0
var _weather_t := 400.0
var _drop_t := 420.0
var _save_t := 120.0
var _cd_attack := 0.0
var _stam_delay := 0.0
var _hurt_flash := 0.0
var _last_hurt_by := ""
var _regrow_t := 0.0
var _jump_cost := false
var _rec_t := 0.0
var _zone_respawn: Array = []
var _use_hold := 0.0
var _use_down := false
var _warn_t := {}
var _spawn_table := {}
var _ghost_type := ""

# ------------------------------------------------------------------ qualidade
func act_radius() -> float:
	return float({"batata": 70.0, "muito_leve": 90.0, "leve": 110.0, "medio": 140.0, "alto": 170.0}.get(str(GameSession.settings.quality), 90.0))

func max_active() -> int:
	return int({"batata": 10, "muito_leve": 16, "leve": 24, "medio": 34, "alto": 46}.get(str(GameSession.settings.quality), 16))

# ------------------------------------------------------------------ criação
func setup(p_seed: int, saved: Dictionary, p_slot: String = "mundo1", p_showcase: bool = false) -> void:
	seed_ = p_seed
	slot = p_slot
	showcase = p_showcase
	rng.seed = p_seed + 1
	loading.emit(0.02, "Carregando a ilha...")
	await get_tree().process_frame
	gen = WorldGen.new(seed_)
	spawn_pos = gen.spawn_point()
	terrain = Terrain.new()
	add_child(terrain)
	terrain.setup(gen)
	terrain.view_dist = float(GameSession.settings.view_dist)
	field = ResourceField.new()
	add_child(field)
	loading.emit(0.12, "Plantando florestas...")
	await get_tree().process_frame
	field.load_flat(gen.res)
	field.build()
	sky = WorldSky.new()
	add_child(sky)
	_creature_root = Node3D.new()
	add_child(_creature_root)
	_struct_root = Node3D.new()
	add_child(_struct_root)
	_cont_root = Node3D.new()
	add_child(_cont_root)
	_place_landmarks()
	pd = PlayerData.new()
	pd.pname = GameSession.player_name
	player = Player.new()
	add_child(player)
	player.setup(self)
	sky.follow = player.cam
	_build_spawn_table()
	var start := spawn_pos
	if showcase:
		focus = _lush_spot()
		start = focus
	if not saved.is_empty():
		_restore_basic(saved)
		var pp: Array = saved.get("player_pos", [spawn_pos.x, spawn_pos.y, spawn_pos.z])
		start = Vector3(float(pp[0]), float(pp[1]), float(pp[2]))
		player.yaw = float(saved.get("yaw", 0.0))
	else:
		tod = 7.0
		player.yaw = PI
	player.global_position = start + Vector3(0, 1.0, 0)
	player.pitch = -0.15
	loading.emit(0.25, "Construindo o terreno...")
	var quiet := 0
	var it := 0
	while quiet < 3 and it < 900:
		var act := terrain.update_view([start], [start], 4)
		quiet = quiet + 1 if act == 0 else 0
		it += 1
		loading.emit(0.25 + 0.3 * minf(1.0, float(it) / 70.0), "Construindo o terreno...")
		await get_tree().process_frame
	loading.emit(0.6, "Povoando a ilha...")
	await get_tree().process_frame
	bots = BotManager.new()
	bots.setup(self)
	if not saved.is_empty():
		_restore_world(saved)
	elif not showcase:
		_fill_zones(true)
		spawn_crate_near(spawn_pos, 60.0, 130.0)
		loading.emit(0.7, "Os sobreviventes acordam...")
		await bots.create_new(6, 26.0)
	if not showcase:
		caves = Caves.new()
		add_child(caves)
		caves.setup(self, not saved.is_empty())
	loading.emit(0.97, "Quase lá...")
	await get_tree().process_frame
	sky.set_time(tod)
	player.active = not showcase
	field.stream(player.global_position, 999)
	_stream_pos = player.global_position
	ready_to_play = true
	loading.emit(1.0, "Pronto")
	if saved.is_empty() and not showcase:
		toast.emit("Você acorda numa praia desconhecida. Colete madeira, pedra e fibra com as mãos.", "info")

func _lush_spot() -> Vector3:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var p := gen.random_land_point(r, [WorldGen.Biome.FOREST, WorldGen.Biome.MEADOW], Vector3(500, 0, 620), 120.0, 0.0)
	return p if p.x >= 0.0 else spawn_pos

func _place_landmarks() -> void:
	obelisks.clear()
	for o in WorldGen.OBELISKS:
		var op := Vector3(float(o[2]), 0.0, float(o[3]))
		op.y = gen.height_at(op.x, op.z)
		var on := VoxelModel.instantiate("obelisk_" + str(o[1]).to_lower(), false)
		on.position = op - Vector3(0, 0.6, 0)
		add_child(on)
		island_props.append(on)
		obelisks.append([str(o[0]), str(o[1]), op])
		if obelisk_pos == Vector3.ZERO and str(o[0]) == "The Island":
			obelisk_pos = op
	for c in WorldGen.ZONES["CAVERNA"][2]:
		_arch("cave_arch", Vector3(c.x, 0, c.y))
	for c in WorldGen.ZONES["CAVERNA_TEK"][2]:
		_arch("cave_tek", Vector3(c.x, 0, c.y))
	valguero_scenery = ValgueroScenery.new()
	add_child(valguero_scenery)
	ice_basalt = IceBasaltScenery.new()
	add_child(ice_basalt)
	ice_basalt.setup(gen)   # cristais, costelas de gelo e colunas de basalto
	valguero_scenery.setup(gen)
	fjordur_scenery = preload("res://scripts/world/fjordur_scenery.gd").new()
	add_child(fjordur_scenery)
	fjordur_scenery.setup(gen)
	var cull := preload("res://scripts/world/island_cull.gd").new()
	cull.roots = [valguero_scenery, ice_basalt, fjordur_scenery]
	cull.props = island_props
	add_child(cull)   # castelos, ponte, forte e vila   # cachoeiras, torres e ruínas da Valguero

func _arch(model: String, p: Vector3) -> void:
	p.y = gen.height_at(p.x, p.z)
	var n := VoxelModel.instantiate(model, false)
	n.position = p - Vector3(0, 0.4, 0)
	n.rotation.y = rng.randf() * TAU
	add_child(n)
	island_props.append(n)
	landmarks.append([model, p])

# ------------------------------------------------------------------ registros de criaturas por zona
func _build_spawn_table() -> void:
	_spawn_table.clear()
	for zn in WorldGen.ZONES:
		_spawn_table[zn] = []
	for sid in Data.species_ids:
		# só entram no mundo os dinos com modelo 3D realista (.glb); os de blocos antigos ficam de fora
		if not GlbModel.has(str(Data.species[sid].get("base_id", sid))):
			continue
		for z in Data.species[sid].zones:
			if _spawn_table.has(z[0]):
				var wz := float(z[1])
				if z[0] == "SEQUOIA" and str(Data.species[sid].get("diet", "")) == "C" and int(Data.species[sid].get("power", 9)) <= 3:
					wz *= 2.5   # a Redwood é perigosa: mais carnívoros pequenos e médios (raptors, carnotauro...)
				_spawn_table[z[0]].append([sid, wz])

func _pick_species(zone: String) -> String:
	var lst: Array = _spawn_table.get(zone, [])
	var total := 0.0
	for e in lst:
		total += float(e[1])
	if total <= 0.0:
		return ""
	var r := rng.randf() * total
	for e in lst:
		r -= float(e[1])
		if r <= 0.0:
			return str(e[0])
	return str(lst[0][0])

func zone_count(zone: String) -> int:
	var n := 0
	for rid in recs:
		if recs[rid].zone == zone and not recs[rid].tamed:
			n += 1
	return n

func _level_for(sid: String, zone: String) -> int:
	var d: Dictionary = Data.species[sid]
	var danger := int(WorldGen.ZONES[zone][1])
	var lo: int = d.lvl[0]
	var hi: int = d.lvl[1]
	var t := pow(rng.randf(), 1.5) * (0.35 + 0.18 * float(danger))
	return clampi(int(lerpf(lo, hi, clampf(t, 0.0, 1.0))), lo, hi + 5)

func spawn_rec(sid: String, lv: int, pos: Vector3, zone: String) -> Dictionary:
	var r := {"id": _next_rid, "sid": sid, "lvl": lv, "pos": pos, "zone": zone, "hp": -1.0, "tor": 0.0, "tamed": false, "name": "", "owner": -2, "follow": true, "saddle": false, "bonus": 0, "fed": 0, "te": 1.0,
		"pts": {}, "yaw": rng.randf() * TAU, "ko": false, "home": pos, "node": null}
	recs[_next_rid] = r
	_next_rid += 1
	return r

## Bichos preferidos de cada ilha (como no ARK): "I" = The Island, "V" = Valguero. Na outra ilha eles aparecem bem menos.
const FAUNA_PREF := {
	"spinosaurus": "I", "titanoboa": "I", "diplodocus": "I", "brontosaurus": "I", "pteranodon": "I", "tapejara": "I", "baryonyx": "I", "pterodactyl": "I",
	"meganeura": "I", "dodo": "I", "terror_bird": "I", "stegosaurus": "I", "parasaur": "I", "dilophosaur": "I", "compy": "I", "ornitholestes": "I", "eoraptor": "I",
	"ankylosaurus": "V", "therizinosaur": "V", "megatherium": "V", "ground_sloth": "V", "paraceratherium": "V", "direwolf": "V", "mammoth": "V", "woolly_rhino": "V",
	"deinonychus": "V", "allosaurus": "V", "carcharodontosaurus": "V", "nodosaurus": "V", "kosmoceratops": "V", "einiosaurus": "V", "pachyrhinosaurus": "V",
	"yutyrannus": "V", "centrosaurus": "V", "deinocheirus": "V", "gallimimus": "V", "iguanodon": "V", "smilodon": "V",
	"wyvern_fire": "R", "wyvern_ice": "R", "griffin": "R", "ceratosaurus": "R", "concavenator": "R", "utahraptor": "R", "megaraptor": "R", "acrocanthosaurus": "R",
	"amargasaurus": "R", "velonasaur": "R", "morellatops": "R", "mamenchisaurus": "R", "nigersaurus": "R", "cryolophosaurus": "R", "argentavis": "R", "carnotaurus": "R"}

## Chance (0 a 1) de um bicho aparecer nesta ilha: o da ilha dele 100%, o da outra ilha só 15%.
func _fauna_chance(sid: String, p: Vector3) -> float:
	var isl := island_at(p.x, p.z, 0.0)
	var code: String = {"The Island": "I", "Valguero": "V", "Ragnarok": "R"}.get(isl, "")
	if code == "":
		return 1.0
	var base := sid.trim_prefix("alfa_").trim_prefix("tek_")
	if not FAUNA_PREF.has(base):
		return 1.0
	var want: String = FAUNA_PREF[base]
	if want == code:
		return 1.0
	if code == "R":
		return 0.5    # bichos da The Island/Valguero ainda aparecem na Ragnarok, só menos
	return 0.15

func _spawn_in_zone(zone: String, allow_near: bool) -> void:
	var sid := _pick_species(zone)
	if sid == "":
		return
	var d: Dictionary = Data.species[sid]
	var p := gen.random_in_zone(rng, zone, bool(d.flying))
	if p.x < 0.0:
		return
	if rng.randf() > _fauna_chance(sid, p):
		return
	if not allow_near and Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length() < 130.0:
		return
	# começo seguro: nada perigoso por perto da praia de partida (alfas e tek ainda mais longe)
	var dsp := Vector2(p.x - spawn_pos.x, p.z - spawn_pos.z).length()
	if dsp < 100.0 and int(d.power) > 1:
		return
	if dsp < 220.0 and (sid.begins_with("alfa_") or sid.begins_with("tek_")):
		return
	var n := 1
	if bool(d.pack):
		n = rng.randi_range(2, 4)
	for i in n:
		var q := p + Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(-4, 4))
		q.x = clampf(q.x, 4.0, WorldGen.WORLD - 4.0)
		q.z = clampf(q.z, 4.0, WorldGen.WORLD - 4.0)
		q.y = gen.height_at(q.x, q.z)
		if q.y > 0.3 or bool(d.flying):
			spawn_rec(sid, _level_for(sid, zone), q, zone)

func _fill_zones(initial: bool) -> void:
	for zone in WorldGen.ZONES:
		var guard := 0
		while zone_count(zone) < int(ZONE_CAP[zone]) and guard < 220:
			_spawn_in_zone(zone, initial)
			guard += 1
	_fill_aquatic(initial)
	# parassauros iniciais (mansos, modelo realista) perto da praia de partida (começo mais amigável)
	var near := 0
	for rid in recs:
		if recs[rid].sid == "parasaur" and Vector2(recs[rid].pos.x - spawn_pos.x, recs[rid].pos.z - spawn_pos.z).length() < 110.0:
			near += 1
	var g := 0
	while near < 3 and g < 40:
		g += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(35.0, 80.0)
		var q := spawn_pos + Vector3(cos(a) * d, 0, sin(a) * d)
		q.y = gen.height_at(q.x, q.z)
		if q.y > 0.6:
			spawn_rec("parasaur", rng.randi_range(1, 6), q, "LITORAL")
			near += 1

func _manage_recs() -> void:
	var pp := player.global_position if not showcase else player.cam.global_position
	var ar := act_radius()
	var cap := max_active()
	var active := creatures.size()
	var cand := []
	for rid in recs:
		var r: Dictionary = recs[rid]
		var d := Vector2(r.pos.x - pp.x, r.pos.z - pp.z).length()
		if r.node == null:
			if d < ar and GlbModel.ready_to_use(str(Data.species[r.sid].get("base_id", r.sid))):
				cand.append([d, rid])
			elif d < ar + 150.0:
				GlbModel.ready_to_use(str(Data.species[r.sid].get("base_id", r.sid)))   # começa a carregar antes de chegar perto
		elif d > ar + 40.0 and not (bool(r.tamed) and r.node.state == Creature.S.MOUNTED):
			_deactivate(r)
		elif bool(r.tamed) and bool(r.follow) and int(r.owner) == -1 and d > 25.0:
			pass
	if bots != null:
		cap = maxi(4, cap)
	cand.sort_custom(func(a, b): return a[0] < b[0])
	for e in cand:
		if creatures.size() >= cap + (6 if true else 0):
			break
		_activate(recs[e[1]])
	# seguidores domados dormentes alcançam o jogador
	for rid in recs:
		var r: Dictionary = recs[rid]
		if r.node == null and bool(r.tamed) and bool(r.follow) and int(r.owner) == -1:
			var d2 := Vector2(r.pos.x - pp.x, r.pos.z - pp.z).length()
			if d2 > ar and d2 < 500.0:
				var dir := Vector3(pp.x - r.pos.x, 0, pp.z - r.pos.z).normalized()
				r.pos += dir * 6.0
				r.pos.y = gen.height_at(r.pos.x, r.pos.z)
	# reposição por zona
	for i in range(_zone_respawn.size() - 1, -1, -1):
		if play_time >= float(_zone_respawn[i][1]):
			var zn: String = _zone_respawn[i][0]
			_zone_respawn.remove_at(i)
			if zone_count(zn) < int(ZONE_CAP[zn]):
				_spawn_in_zone(zn, false)

func _activate(r: Dictionary) -> void:
	var c := spawn_creature(str(r.sid), int(r.lvl), r.pos)
	c.rec = r
	r.node = c
	c.apply_rec(r)

func _deactivate(r: Dictionary) -> void:
	var c: Creature = r.node
	if c == null or not is_instance_valid(c):
		r.node = null
		return
	c.sync_rec()
	creatures.erase(c.cid)
	if player.mount == c:
		return
	c.queue_free()
	r.node = null

func spawn_creature(sid: String, lv: int, pos: Vector3) -> Creature:
	var c := Creature.new()
	c.name = "c%d" % _next_cid
	_creature_root.add_child(c)
	c.setup(self, _next_cid, sid, lv, pos, rng)
	creatures[_next_cid] = c
	_next_cid += 1
	return c

func creature_died(c: Creature) -> void:
	var r := c.rec
	if not r.is_empty():
		r.node = null
		recs.erase(int(r.id))
		if not c.tamed:
			_zone_respawn.append([str(r.zone), play_time + rng.randf_range(120.0, 220.0)])
	if c.tamed:
		toast.emit("%s morreu." % c.cname, "bad")
		return
	var items := {}
	for k in c.def.drops:
		items[k] = int(c.def.drops[k]) + int(c.level / 8)
	# o corpo pode ser golpeado para tirar carne, couro e outros recursos (como no ARK)
	var hpd := float(c.def.hp)
	items["carne_crua"] = int(items.get("carne_crua", 0)) + clampi(int(hpd / 14.0), 4, 70)
	if Data.items.has("pele"):
		items["pele"] = int(items.get("pele", 0)) + clampi(int(hpd / 35.0), 1, 24)
	if hpd >= 250.0 and Data.items.has("queratina"):
		items["queratina"] = int(items.get("queratina", 0)) + clampi(int(hpd / 120.0), 1, 12)
	c.carcass = items.duplicate()
	c.carcass_total = items.duplicate()
	if not c.stolen.is_empty() and showcase == false:
		_make_container("bag", "Restos de %s" % str(c.def.name), c.position, c.stolen.duplicate(), 240.0)
	if player != null and c.hp <= 0.0 and Vector2(c.position.x - player.global_position.x, c.position.z - player.global_position.z).length() < 40.0 and _last_attacker_player(c):
		pd.kills += 1
		_gain_xp(int(10.0 * (1.0 + c.level * 0.5) * (1.0 + float(c.def.hp) / 300.0)), "Abateu %s" % str(c.def.name))

func _last_attacker_player(_c: Creature) -> bool:
	return true

func alert_pack(c: Creature) -> void:
	for id in creatures:
		var o: Creature = creatures[id]
		if o != c and o.sid == c.sid and not o.tamed and o.state in [Creature.S.IDLE, Creature.S.WANDER, Creature.S.EAT, Creature.S.ALERT] and o.position.distance_to(c.position) < 35.0:
			o.state = Creature.S.CHASE
			o.timer = 9.0

func pack_size(c: Creature) -> int:
	var n := 0
	for id in creatures:
		var o: Creature = creatures[id]
		if o.sid == c.sid and o.state != Creature.S.DEAD and o.position.distance_to(c.position) < 18.0:
			n += 1
	return n

func nearest_threat(c: Creature, r: float) -> Creature:
	var best: Creature = null
	var bd := r
	for id in creatures:
		var o: Creature = creatures[id]
		if o == c or o.state == Creature.S.DEAD or o.tamed or not o.is_predator() or int(o.def.power) < int(c.def.power):
			continue
		var d := o.position.distance_to(c.position)
		if d < bd:
			bd = d
			best = o
	return best

func nearest_prey(c: Creature, r: float) -> Creature:
	var best: Creature = null
	var bd := r
	for id in creatures:
		var o: Creature = creatures[id]
		if o == c or o.state == Creature.S.DEAD or o.tamed or o.is_predator() or int(o.def.power) >= int(c.def.power) or float(o.def.length) > float(c.def.length) * 0.9:
			continue
		var d := o.position.distance_to(c.position)
		if d < bd:
			bd = d
			best = o
	return best

func bot_pos(id: int) -> Vector3:
	return bots.pos_of(id) if bots != null else Vector3.ZERO

# ------------------------------------------------------------------ laço principal
func island_at(x: float, z: float, margin: float = 0.0) -> String:
	for b in WorldGen.ISLAND_BOXES:
		if x >= float(b[1]) - margin and x <= float(b[1]) + float(b[3]) + margin and z >= float(b[2]) - margin and z <= float(b[2]) + float(b[4]) + margin:
			return str(b[0])
	return ""

## Descobre o mapa em volta de um ponto (a neblina do mapa vai sumindo conforme o jogador anda).
func reveal_around(p: Vector3, r: float) -> void:
	var n := int(ceil(WorldGen.WORLD / FOG_CELL))
	if fog.size() != n * n:
		fog.resize(n * n)
		fog.fill(0)
	var ci := int(p.x / FOG_CELL)
	var cj := int(p.z / FOG_CELL)
	var rc := int(ceil(r / FOG_CELL))
	for dj in range(-rc, rc + 1):
		for di in range(-rc, rc + 1):
			if di * di + dj * dj > rc * rc:
				continue
			var i := ci + di
			var j := cj + dj
			if i >= 0 and i < n and j >= 0 and j < n:
				fog[j * n + i] = 1

func is_fog_revealed(i: int, j: int) -> bool:
	var n := int(ceil(WorldGen.WORLD / FOG_CELL))
	return fog.size() == n * n and i >= 0 and i < n and j >= 0 and j < n and fog[j * n + i] == 1

## Lugares para renascer (Zona Sul/Norte/Leste/Oeste 1 a 3) das ilhas já visitadas, para a tela de morte e as camas.
func respawn_regions() -> Array:
	var out: Array = []
	for r in WorldGen.REGIONS:
		if is_island_unlocked(str(r[0])):
			var pos := Vector3(float(r[2]), 0.0, float(r[3]))
			var g := HudExt.coords(pos)
			out.append({"island": str(r[0]), "name": str(r[1]), "pos": pos, "lat": float(g.lat), "lon": float(g.lon)})
	return out

func is_island_unlocked(n: String) -> bool:
	return bool(unlocked_islands.get(n, false))

func _check_islands(dt: float) -> void:
	_isl_t -= dt
	if _isl_t > 0.0 or player == null or showcase:
		return
	_isl_t = 1.0
	var n := island_at(player.global_position.x, player.global_position.z, 40.0)
	if n != "" and not is_island_unlocked(n):
		unlocked_islands[n] = true
		toast.emit("Nova ilha descoberta: %s!" % n, "good")
	reveal_around(player.global_position, 170.0)

func _process(dt: float) -> void:
	_check_islands(dt)
	if not ready_to_play:
		return
	play_time += dt
	tod += dt * 24.0 / DAY_SECONDS
	if tod >= 24.0:
		tod -= 24.0
		day += 1
	_sky_t += dt
	if _sky_t > 0.25:
		_sky_t = 0.0
		sky.set_time(tod)
	_col_t += dt
	if _col_t > 0.4 and player != null:
		_col_t = 0.0
		field.update_colliders(player.global_position)
		var jump: bool = player.global_position.distance_to(_stream_pos) > 90.0
		_stream_pos = player.global_position if jump else _stream_pos
		field.stream(player.global_position, 99 if jump else 2)   # só existe desenho de árvores/pedras perto do jogador
	_do_weather(dt)
	_stream_t += dt
	if _stream_t > 0.12:
		_stream_t = 0.0
		var pos := player.global_position if not showcase else player.cam.global_position
		terrain.update_view([pos], [pos], 3 if player.mount == null else 5)
	_rec_t += dt
	if _rec_t > 0.4:
		_rec_t = 0.0
		_manage_recs()
	_tick_creatures(dt)
	_tick_breeding(dt)
	if showcase:
		return
	if bots != null:
		bots.tick(dt)
	if caves != null:
		caves.tick(dt)
	_cd_attack = maxf(0.0, _cd_attack - dt)
	_hurt_flash = maxf(0.0, _hurt_flash - dt)
	blind_t = maxf(0.0, blind_t - dt)
	if venom_t > 0.0:
		venom_t -= dt
		pd.hp -= 1.2 * dt
	if dead:
		_respawn_t -= dt
		return
	_survival(dt)
	_tick_queue(dt)
	_tick_regrow(dt)
	_tick_fx(dt)
	_tick_structs(dt)
	_tick_ko_inventories(dt)
	_tick_drops(dt)
	_tick_containers(dt)
	if _use_down:
		_use_hold += dt
		if _use_hold > 0.7 and _use_hold < 0.8 and not target.is_empty() and target.kind == "structure":
			toast.emit("Continue segurando para RECOLHER a estrutura...", "info")
		if _use_hold > 2.2 and not target.is_empty() and target.kind == "structure":
			_use_hold = -99.0
			demolish(int(target.id))
	_save_t -= dt
	if _save_t <= 0.0:
		_save_t = 120.0
		save_game()
	_tgt_t += dt
	if _tgt_t > 0.08:
		_tgt_t = 0.0
		target = find_target()
	if build_type != "":
		_update_ghost()

func _do_weather(dt: float) -> void:
	_weather_t -= dt
	if _weather_t <= 0.0:
		var r := rng.randf()
		weather = 0 if r < 0.6 else (1 if r < 0.82 else 2)
		_weather_t = rng.randf_range(240.0, 540.0)
		sky.set_weather(weather)
		if weather == 2 and not showcase:
			toast.emit("Começou a chover.", "info")

func hours_text() -> String:
	return "Dia %d  %02d:%02d" % [day, int(tod), int((tod - floorf(tod)) * 60.0)]

## ---- REPRODUÇÃO: macho + fêmea domados da mesma espécie, adultos, perto um do outro, namoram e aparece um OVO.
var hatching: Array = []   # [sid, pos, segundos restantes]
var _breed_acc := 0.0

func _tick_breeding(dt: float) -> void:
	for i in range(hatching.size() - 1, -1, -1):
		hatching[i][2] = float(hatching[i][2]) - dt
		if float(hatching[i][2]) <= 0.0:
			_hatch(str(hatching[i][0]), hatching[i][1] as Vector3)
			hatching.remove_at(i)
	_breed_acc += dt
	if _breed_acc < 2.0:
		return
	var step := _breed_acc
	_breed_acc = 0.0
	var tamed_list: Array = []
	for id in creatures:
		var c: Creature = creatures[id]
		if c.tamed and c.grow <= 0.0 and c.state != Creature.S.KO and c.state != Creature.S.DEAD and c.state != Creature.S.MOUNTED:
			tamed_list.append(c)
	for c in tamed_list:
		if not c.is_female() or c.mate_cd > 0.0:
			continue
		var partner: Creature = null
		for o in tamed_list:
			if o != c and o.sid == c.sid and not o.is_female() and o.mate_cd <= 0.0 and o.position.distance_to(c.position) < 14.0:
				partner = o
				break
		if partner == null:
			c.mate_t = 0.0
			continue
		c.mate_t += step
		partner.mate_t = c.mate_t
		if c.mate_t >= 45.0:
			c.mate_t = 0.0
			c.mate_cd = 900.0
			partner.mate_cd = 900.0
			var egg: String = "ovo_" + str(c.sid)
			if Data.items.has(egg):
				_make_container("bag", "Ovo de %s" % str(c.def.name), (c.position + partner.position) * 0.5, {egg: 1}, 900.0)
				toast.emit("Um ovo de %s apareceu!" % str(c.def.name), "good")

func place_egg(egg_id: String) -> void:
	var sid := egg_id.trim_prefix("ovo_")
	if not Data.species.has(sid):
		return
	var pos := player.global_position + Vector3(0, 0, 0)
	hatching.append([sid, pos, 180.0])
	pd.inv.remove(egg_id, 1)
	inventory_changed.emit()
	toast.emit("Ovo no chão. Fique por perto: choca em 3 minutos.", "info")

func _hatch(sid: String, pos: Vector3) -> void:
	var lv := int(Data.species[sid].lvl[0])
	var r := spawn_rec(sid, lv, pos, "")
	r.tamed = true
	r.owner = -1
	r.follow = true
	r.grow = 600.0
	r.te = 1.0
	_activate(r)
	toast.emit("O ovo chocou: nasceu um filhote de %s!" % str(Data.species[sid].name), "good")
	_big_toast_hatch(sid)

func _big_toast_hatch(sid: String) -> void:
	toast.emit("NASCEU: %s!" % str(Data.species[sid].name), "big")

func _tick_creatures(dt: float) -> void:
	var pl := player
	var pp := pl.global_position if not showcase else pl.cam.global_position
	var dead_list := []
	var vd := float(GameSession.settings.view_dist) + 30.0
	for id in creatures:
		var c: Creature = creatures[id]
		if caves != null and caves.inside >= 0 and not c.in_cave:
			c.visible = false
			continue   # quem está lá em cima não alcança o jogador dentro da caverna
		var dd := Vector2(c.position.x - pp.x, c.position.z - pp.z).length()
		var vis := dd < vd
		if c.visible != vis:
			c.visible = vis
		# longe do jogador a IA roda menos vezes (3x e 6x menos), com o tempo acumulado: poupa CPU do celular
		var every := 1 if dd < 70.0 else (3 if dd < 140.0 else 6)
		var acc: float = float(c.get_meta("acc", 0.0)) + dt
		if every == 1 or (Engine.get_process_frames() + int(id)) % every == 0:
			c.tick(acc, pl, dd)
			acc = 0.0
		c.set_meta("acc", acc)
		if c.state == Creature.S.DEAD and c.dead_t > 120.0:
			dead_list.append(id)
		elif not c.rec.is_empty() and Engine.get_process_frames() % 30 == 0:
			c.sync_rec()
	for id in dead_list:
		creatures[id].queue_free()
		creatures.erase(id)
	if not showcase and player.mount == null and not dead:
		for id in creatures:
			var c2: Creature = creatures[id]
			if c2.state == Creature.S.DEAD or c2.state == Creature.S.KO or not c2.visible:
				continue
			var off := Vector2(player.global_position.x - c2.position.x, player.global_position.z - c2.position.z)
			var rr := float(c2.def.radius) + 0.45
			if off.length() < rr and off.length() > 0.01 and absf(player.global_position.y - c2.position.y) < float(c2.def.height):
				var push := off.normalized() * (rr - off.length())
				player.global_position += Vector3(push.x, 0, push.y) * 0.6

# ------------------------------------------------------------------ jogador: dano, morte
func armor_def() -> float:
	var d := 0.0
	for s in pd.armor:
		if pd.armor[s] != "":
			d += float(Data.items[pd.armor[s]].armor.def)
	return d

func armor_warm() -> float:
	var w := 0.0
	for s in pd.armor:
		if pd.armor[s] != "":
			w += float(Data.items[pd.armor[s]].armor.warm)
	return w

func hurt_player(dmg: float, src: Creature) -> void:
	if dead or pd == null or showcase:
		return
	pd.hp -= dmg * (1.0 - minf(0.75, armor_def()))
	_last_hurt_by = str(src.def.name) if src != null else ""
	_hurt_flash = 0.4
	player.hurt()
	stats_changed.emit()
	if pd.hp <= 0.0:
		_die()

func spit_at_player(c: Creature) -> void:
	if showcase or dead:
		return
	# bola de veneno verde sai da boca e voa até o jogador (arco curto); o efeito entra quando ela acerta
	var fwd := Vector3(sin(c.yaw), 0, cos(c.yaw))
	var from: Vector3 = c.position + Vector3(0, float(c.def.height) * 0.75, 0) + fwd * float(c.def.length) * 0.35
	var to: Vector3 = player.global_position + Vector3(0, 1.3, 0)
	_spit_fx(from, to)
	var fly := clampf(from.distance_to(to) / 22.0, 0.25, 0.7)
	await get_tree().create_timer(fly).timeout
	if dead:
		return
	blind_t = 7.0
	venom_t = 6.0
	toast.emit("%s cuspiu veneno! Sua visão ficou turva." % str(c.def.name), "bad")

## Efeito visual do cuspe de veneno: bola verde brilhante com rastro de gotas e respingo ao acertar.
func _spit_fx(from: Vector3, to: Vector3) -> void:
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	ball.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.95, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.4, 1.0, 0.15)
	mat.emission_energy_multiplier = 2.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ball.material_override = mat
	ball.position = from
	add_child(ball)
	var trail := CPUParticles3D.new()
	trail.amount = 22
	trail.lifetime = 0.45
	trail.emitting = true
	trail.local_coords = false
	trail.direction = Vector3.DOWN
	trail.spread = 35.0
	trail.initial_velocity_min = 0.3
	trail.initial_velocity_max = 1.2
	trail.gravity = Vector3(0, -6.0, 0)
	trail.scale_amount_min = 0.5
	trail.scale_amount_max = 1.0
	var tm := SphereMesh.new()
	tm.radius = 0.06
	tm.height = 0.12
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.55, 1.0, 0.25)
	tmat.emission_enabled = true
	tmat.emission = Color(0.4, 1.0, 0.1)
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.material = tmat
	trail.mesh = tm
	ball.add_child(trail)
	var dur := clampf(from.distance_to(to) / 22.0, 0.25, 0.7)
	var tw := ball.create_tween()
	tw.tween_method(func(k: float) -> void:
		ball.position = from.lerp(to, k) + Vector3(0, sin(PI * k) * 0.9, 0), 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		var sp := CPUParticles3D.new()
		sp.one_shot = true
		sp.emitting = true
		sp.amount = 26
		sp.lifetime = 0.6
		sp.explosiveness = 1.0
		sp.direction = Vector3.UP
		sp.spread = 80.0
		sp.initial_velocity_min = 1.5
		sp.initial_velocity_max = 4.0
		sp.gravity = Vector3(0, -9.0, 0)
		sp.mesh = tm
		sp.position = to
		add_child(sp)
		get_tree().create_timer(1.0).timeout.connect(sp.queue_free)
		ball.queue_free())

func steal_from_player(c: Creature) -> void:
	var opts := []
	for i in pd.inv.size:
		if not pd.inv.slots[i].is_empty():
			opts.append(i)
	if opts.is_empty():
		hurt_player(2.0, c)
		return
	var i: int = opts[rng.randi() % opts.size()]
	var st := pd.inv.take_slot(i, rng.randi_range(1, 6))
	c.stolen[st.id] = int(c.stolen.get(st.id, 0)) + int(st.n)
	toast.emit("%s roubou %d %s! Mate-o para recuperar." % [str(c.def.name), st.n, Data.items[st.id].name], "bad")
	_refresh_hand()
	inventory_changed.emit()

func hurt_flash() -> float:
	return _hurt_flash

func _die() -> void:
	if dead:
		return
	dead = true
	player.active = false
	if player.mount != null:
		dismount()
	var items := {}
	for s in pd.inv.slots:
		if not s.is_empty():
			items[s.id] = int(items.get(s.id, 0)) + int(s.n)
	for sl in pd.armor:
		if pd.armor[sl] != "":
			items[pd.armor[sl]] = 1
			pd.armor[sl] = ""
	if not items.is_empty():
		_make_container("bag", "Mochila de %s" % pd.pname, player.global_position, items, 600.0)
		pd.inv.deserialize([])
	_respawn_t = 3.0
	toast.emit("Você morreu%s." % (" (%s)" % _last_hurt_by if _last_hurt_by != "" else ""), "bad")
	player_died.emit()

## Lugares onde dá para renascer (estilo ARK): praia, camas suas e companheiros da tribo.
func spawn_options() -> Array:
	var out: Array = [{"name": "Praia (renascer de novo)", "pos": spawn_pos}]
	var n := 0
	for sid in structures:
		var st: Dictionary = structures[sid]
		if str(st.type).begins_with("cama") and int(st.get("owner", -1)) == -1:
			n += 1
			out.append({"name": "Minha cama %d" % n, "pos": (st.pos as Vector3) + Vector3(0, 0.2, 1.4)})
	if n == 0 and pd.bed_pos.x >= 0.0:
		out.append({"name": "Minha cama", "pos": pd.bed_pos})
	if bots != null:
		for b in bots.bots:
			if bool(b.joined) and float(b.respawn_in) < 0.0:
				out.append({"name": "Perto de %s" % str(b.name), "pos": (b.pos as Vector3) + Vector3(2.0, 0.5, 0)})
	return out

func respawn(where: Vector3 = Vector3(-1, -1, -1)) -> void:
	if not dead:
		return
	pd.hp = pd.max_hp()
	pd.food = pd.max_food() * 0.6
	pd.water = pd.max_water() * 0.6
	pd.stam = pd.max_stam()
	pd.temp = 37.0
	pd.o2 = pd.max_o2()
	venom_t = 0.0
	blind_t = 0.0
	var at := spawn_pos
	if pd.bed_pos.x >= 0.0:
		at = pd.bed_pos
	if where.y > -0.5:
		at = where
	player.global_position = at + Vector3(0, 1.5, 0)
	player.velocity = Vector3.ZERO
	terrain.update_view([at], [at], 20)
	dead = false
	player.active = true
	_refresh_hand()
	stats_changed.emit()
	inventory_changed.emit()
	toast.emit("Você reapareceu. Sua mochila ficou onde você caiu.", "info")

# ------------------------------------------------------------------ sobrevivência
func _ambient_temp(p: Vector3) -> float:
	var b := gen.biome_at(p.x, p.z)
	var t: float = [20.0, 27.0, 23.0, 25.0, 28.0, -4.0, 14.0, 24.0, 18.0, 36.0, 60.0][b]
	t -= maxf(0.0, p.y - 8.0) * 0.3
	t += cos((tod - 14.0) / 24.0 * TAU) * 7.0
	if weather == 2:
		t -= 5.0
	elif weather == 1:
		t -= 2.0
	return t

func _survival(dt: float) -> void:
	var p := player
	var sprint_move := p.sprinting and p.speed_h > 1.0
	_stam_delay = maxf(0.0, _stam_delay - dt)
	if sprint_move or (p.swimming and p.speed_h > 0.5):
		pd.stam = maxf(0.0, pd.stam - (5.5 if sprint_move else 2.0) * dt)
		_stam_delay = 0.9
	elif _stam_delay <= 0.0:
		pd.stam = minf(pd.max_stam(), pd.stam + 18.0 * dt)
	if _jump_cost:
		_jump_cost = false
		pd.stam = maxf(0.0, pd.stam - 4.0)
		_stam_delay = 0.6
	if gen.biome_at(p.global_position.x, p.global_position.z) == WorldGen.Biome.LAVA:
		pd.hp -= 25.0 * dt
		if pd.hp <= 0.0:
			_last_hurt_by = "lava"
			_die()
			return
	_surv_t += dt
	if _surv_t >= 1.0:
		var s := _surv_t
		_surv_t = 0.0
		pd.food = maxf(0.0, pd.food - 0.085 * s * (1.4 if sprint_move else 1.0))
		pd.water = maxf(0.0, pd.water - 0.13 * s * (1.4 if sprint_move else 1.0) * (1.5 if pd.temp > 39.0 else 1.0))
		var amb := _ambient_temp(p.global_position)
		var target_t := 37.0 + (amb - 22.0) * 0.1 - pd.fort() * 0.04 + armor_warm() * 0.12 + (3.0 if _fire_near(p.global_position, 9.0) else 0.0)
		pd.temp = move_toward(pd.temp, target_t, 0.05 * s)
		if pd.food <= 0.0 or pd.water <= 0.0:
			pd.hp -= 0.9 * s
		elif pd.food > pd.max_food() * 0.35 and pd.water > pd.max_water() * 0.35 and pd.hp < pd.max_hp():
			pd.hp = minf(pd.max_hp(), pd.hp + 0.4 * s)
		if pd.temp < 33.5:
			pd.hp -= 0.5 * s
			_warn("cold", "Você está com hipotermia! Aqueça-se perto de uma fogueira.")
		elif pd.temp > 40.0:
			pd.hp -= 0.4 * s
			_warn("hot", "Você está com hipertermia! Procure sombra e água.")
		if pd.food < pd.max_food() * 0.2:
			_warn("food", "Você está com fome.")
		if pd.water < pd.max_water() * 0.2:
			_warn("water", "Você está com sede.")
		if p.submerged:
			pd.o2 = maxf(0.0, pd.o2 - 9.0 * s)
			if pd.o2 <= 0.0:
				pd.hp -= 7.0 * s
		else:
			pd.o2 = minf(pd.max_o2(), pd.o2 + 40.0 * s)
		stats_changed.emit()
		if pd.hp <= 0.0:
			_last_hurt_by = ""
			_die()

func _warn(k: String, msg: String) -> void:
	if play_time - float(_warn_t.get(k, -99.0)) > 45.0:
		_warn_t[k] = play_time
		toast.emit(msg, "bad")

func player_jumped() -> void:
	_jump_cost = true

func _fire_near(p: Vector3, r: float) -> bool:
	for sid in structures:
		var s: Dictionary = structures[sid]
		if s.type == "fogueira" and (s.pos as Vector3).distance_to(p) < r:
			return true
	return false

## XP mais generoso (v7): tudo rende 2,5x e cada nível pede menos (Data.xp_needed), para subir de nível sem moer.
const XP_MULT := 2.5

func _gain_xp(n: int, why: String = "") -> void:
	n = int(ceil(float(n) * XP_MULT))
	var up := pd.add_xp(n)
	if why != "":
		toast.emit("%s  +%d XP" % [why, n], "xp")
	if up:
		toast.emit("Você subiu para o nível %d! (+1 ponto de atributo, +pontos de engrama)" % pd.lvl, "good")
		toast.emit("NÍVEL AUMENTADO!  Nv %d" % pd.lvl, "big")
		get_tree().create_timer(2.4).timeout.connect(func(): toast.emit("LEVEL-UP DISPONÍVEL  Gaste seus pontos em Perfil e Engramas", "big"))
		levelled_up.emit()
	stats_changed.emit()

func _gain_xp_quiet(n: int) -> void:
	if pd.add_xp(int(ceil(float(n) * XP_MULT))):
		toast.emit("Você subiu para o nível %d! (+1 ponto de atributo, +pontos de engrama)" % pd.lvl, "good")
		levelled_up.emit()
	stats_changed.emit()

# ------------------------------------------------------------------ alvo
func find_target() -> Dictionary:
	var cam := player.cam
	var o := cam.global_position
	var d := -cam.global_transform.basis.z
	var pp := player.global_position
	var best := {}
	var best_t := 1e9
	var reach := 80.0 if spy_on else 26.0
	for id in creatures:
		var c: Creature = creatures[id]
		if not c.visible or c == player.mount:
			continue
		var cen := c.position + Vector3(0, float(c.def.height) * 0.5 + c.alt, 0)
		var rad := maxf(float(c.def.radius), float(c.def.height) * 0.35) + 0.5
		var t := (cen - o).dot(d)
		if t < 0.0 or t > reach + 6.0:
			continue
		var dh := Vector2(c.position.x - pp.x, c.position.z - pp.z).length()
		if (cen - (o + d * t)).length() <= rad and dh < reach:
			if t < best_t:
				best_t = t
				best = {"kind": "creature", "obj": c, "name": str(c.def.name), "dist": dh}
	if bots != null:
		var b := bots.find_actor(o, d, 30.0 if not spy_on else 70.0)
		if not b.is_empty() and float(b.t) < best_t:
			best_t = float(b.t)
			best = {"kind": "bot", "id": b.id, "name": str(b.name), "dist": float(b.dist)}
	var ri := field.pick(o, d, 12.0, pp, 3.6)
	if ri >= 0:
		var t2 := (field.center_of(ri) - o).dot(d)
		if t2 < best_t:
			best_t = t2
			var nt: String = Data.NODE_KEYS[field.rtype[ri]]
			best = {"kind": "resource", "id": ri, "name": str(Data.nodes[nt].name), "dist": pp.distance_to(field.rpos[ri])}
	for cid in containers:
		var ct: Dictionary = containers[cid]
		var cen2: Vector3 = (ct.pos as Vector3) + Vector3(0, 0.5, 0)
		var t3 := (cen2 - o).dot(d)
		if t3 > 0.0 and t3 < 12.0 and (cen2 - (o + d * t3)).length() < 0.9 and pp.distance_to(ct.pos) < 4.2 and t3 < best_t:
			best_t = t3
			best = {"kind": "container", "id": cid, "name": str(ct.name), "dist": pp.distance_to(ct.pos)}
	for sid in structures:
		var st: Dictionary = structures[sid]
		var sz: Vector3 = Data.structures[st.type].size
		var cen3: Vector3 = (st.pos as Vector3) + Vector3(0, sz.y * 0.5 + (1.3 if Data.base_of(st.type) == "parede" or Data.base_of(st.type) == "porta" else 0.0), 0)
		var t4 := (cen3 - o).dot(d)
		if t4 > 0.0 and t4 < 12.0 and (cen3 - (o + d * t4)).length() < maxf(sz.x, sz.y) * 0.55 and pp.distance_to(st.pos) < 4.6 and t4 < best_t:
			best_t = t4
			best = {"kind": "structure", "id": sid, "name": str(Data.structures[st.type].name), "dist": pp.distance_to(st.pos)}
	if best.is_empty() and d.y < -0.05:
		var tw := (WorldGen.WATER_Y - o.y) / d.y
		if tw > 0.0 and tw < 9.0:
			var hit := o + d * tw
			if Vector2(hit.x - pp.x, hit.z - pp.z).length() < 4.2 and gen.height_at(hit.x, hit.z) < -0.2:
				best = {"kind": "water", "name": "Água", "dist": 2.0}
	return best

func prompt_text() -> String:
	if target.is_empty() or build_type != "":
		return ""
	match target.kind:
		"resource":
			var nt: String = Data.NODE_KEYS[field.rtype[target.id]]
			var nd: Dictionary = Data.nodes[nt]
			var tool_need := ""
			if nd.tool == "axe": tool_need = "  (melhor com machado)"
			elif nd.tool == "pick": tool_need = "  (melhor com picareta)"
			return "[Atacar] %s%s" % [nd.verb, tool_need]
		"creature":
			var c: Creature = target.obj
			if c.tamed:
				return "[Usar] Abrir painel" + ("  /  Montar" if c.can_mount() else ("  /  Equipar sela" if bool(c.def.mount) and not c.saddled else ""))
			if c.state == Creature.S.DEAD:
				return "[Atacar] Colher carne e couro (faca/machado rende mais)"
			return "[Usar] Alimentar com o item na mão  /  [Atacar] Bater"
		"bot":
			return "[Usar] Conversar com %s" % str(target.name)
		"container":
			return "[Usar] Abrir %s" % target.name
		"structure":
			var t: String = structures[target.id].type
			return "[Usar] %s   (segure para demolir)" % ("Abrir/fechar porta" if Data.base_of(t) == "porta" else ("Abrir %s" % target.name if Data.structures[t].has("container") else target.name))
		"water":
			return "[Usar] Beber água"
	return ""

# ------------------------------------------------------------------ ações do jogador
func primary_action() -> void:
	if dead or _cd_attack > 0.0:
		return
	if build_type != "":
		_cd_attack = 0.35
		confirm_build()
		return
	var held_id := pd.held_id()
	if held_id != "" and bool(Data.items[held_id].get("map", false)):
		map_requested.emit()
		return
	if held_id != "" and bool(Data.items[held_id].get("ranged", false)):
		_shoot_bow()
		return
	if held_id != "" and Data.items[held_id].has("throw"):
		_throw_bola(held_id)
		return
	if pd.stam < 3.0:
		return
	var t := find_target()
	_cd_attack = 0.5
	player.do_action("hit")
	pd.stam = maxf(0.0, pd.stam - 2.0)
	_stam_delay = 0.6
	if t.is_empty():
		return
	if t.kind == "resource" and float(t.dist) < 4.4:
		_harvest(int(t.id))
	elif t.kind == "creature":
		var c: Creature = t.obj
		if c.state == Creature.S.DEAD and not c.tamed:
			if float(t.dist) < 3.8 + float(c.def.radius):
				_harvest_corpse(c)
			return
		if c.tamed:
			return
		if float(t.dist) < 3.6 + float(c.def.radius):
			var w := Data.weapon_of(pd.held_id())
			c.on_hit(player.global_position, float(w.dmg) * pd.melee_mul(), float(w.torpor) * pd.melee_mul())
			_wear_tool()

## Bater no corpo do dino: cada golpe tira uma parte (facas/machados rendem mais); no fim o corpo some.
func _harvest_corpse(c: Creature) -> void:
	if c.carcass.is_empty():
		return
	var hid := pd.held_id()
	var cutter := hid != "" and (hid.begins_with("faca") or hid.begins_with("adaga") or hid.begins_with("machete") or hid.begins_with("machado") or hid.begins_with("espada") or hid.begins_with("katana") or hid.begins_with("foice") or hid.begins_with("lanca"))
	var parts := 4 if cutter else 8
	var got := []
	for k in c.carcass.keys():
		var tot := int(c.carcass_total.get(k, 1))
		var n := mini(int(c.carcass[k]), maxi(1, int(ceil(float(tot) / float(parts)))))
		if n <= 0:
			continue
		var left: int = pd.inv.add(k, n)
		var taken := n - left
		c.carcass[k] = int(c.carcass[k]) - taken
		if c.carcass[k] <= 0:
			c.carcass.erase(k)
		if taken > 0:
			got.append("+%d %s" % [taken, Data.items[k].name])
		if left > 0:
			toast.emit("Sem espaço no inventário.", "bad")
			break
	c._blood(8, c.position)
	if not got.is_empty():
		toast.emit("  ".join(got), "item")
	_wear_tool()
	inventory_changed.emit()
	if c.carcass.is_empty():
		c.dead_t = 121.0   # corpo vazio: some

var ammo_sel := "flecha_narc"

## Tipo de munição da arma na mão (flecha, virote, bala, dardo, cartucho, pedra); o arco usa "arrow".
func ammo_kind() -> String:
	var h := pd.held_id()
	return str(Data.items[h].get("ammo", "arrow")) if h != "" and Data.items.has(h) else "arrow"

## Todas as munições do tipo certo que o jogador TEM na mochila, da mais fraca para a mais forte.
func ammo_owned() -> Array:
	var k := ammo_kind()
	var out: Array = []
	for id in Data.item_ids:
		var it: Dictionary = Data.items[id]
		if it.has("arrow") and str(it.get("akind", "arrow")) == k and pd.inv.count(id) > 0:
			out.append(id)
	out.sort_custom(func(a, b): return float(Data.items[a].arrow.dmg) + float(Data.items[a].arrow.torpor) < float(Data.items[b].arrow.dmg) + float(Data.items[b].arrow.torpor))
	return out

func toggle_ammo() -> void:
	var own := ammo_owned()
	if own.is_empty():
		toast.emit("Sem munição para esta arma.", "bad")
		return
	var i := own.find(ammo_sel)
	ammo_sel = own[(i + 1) % own.size()]
	toast.emit("Munição: %s" % Data.items[ammo_sel].name, "info")
	inventory_changed.emit()

func current_ammo() -> String:
	var own := ammo_owned()
	if own.is_empty():
		return ""
	return ammo_sel if own.has(ammo_sel) else own[0]

func ray_creature(o: Vector3, d: Vector3, maxd: float, skip_tamed: bool = true) -> Dictionary:
	var best := {}
	var bt := 1e9
	for id in creatures:
		var c: Creature = creatures[id]
		if not c.visible or c == player.mount or (skip_tamed and c.tamed):
			continue
		var cen := c.position + Vector3(0, float(c.def.height) * 0.5 + c.alt, 0)
		var rad := maxf(float(c.def.radius), float(c.def.height) * 0.4) + 0.35
		var t := (cen - o).dot(d)
		if t > 0.0 and t < maxd and (cen - (o + d * t)).length() <= rad and t < bt:
			bt = t
			best = {"c": c, "t": t}
	return best

## Joga a boleadeira na mira: prende a criatura (voadora cai) por alguns segundos.
func _throw_bola(id: String) -> void:
	_cd_attack = 1.1
	player.do_action("use")
	pd.inv.remove(id, 1)
	var o := player.cam.global_position
	var d := -player.cam.global_transform.basis.z
	var hit := ray_creature(o, d, 32.0)
	_tracer(o + d * 0.8 + Vector3(0, -0.15, 0), o + d * (float(hit.t) if not hit.is_empty() else 25.0))
	if hit.is_empty():
		toast.emit("A boleadeira errou o alvo.", "info")
	else:
		var c: Creature = hit.c
		c.snare(float(Data.items[id].throw))
		toast.emit("Boleadeira acertou %s! Preso por %d s." % [str(c.def.name), int(Data.items[id].throw)], "good")
	_refresh_hand()
	inventory_changed.emit()

func _shoot_bow() -> void:
	var ammo := current_ammo()
	if ammo == "":
		toast.emit("Sem munição (%s). Fabrique mais na bancada." % {"arrow": "flechas", "bolt": "virotes", "bullet": "balas", "dart": "dardos", "shell": "cartuchos", "stone": "pedras lisas"}.get(ammo_kind(), "munição"), "bad")
		_cd_attack = 0.5
		return
	if pd.stam < 4.0:
		return
	_cd_attack = 0.95
	pd.stam = maxf(0.0, pd.stam - 3.0)
	_stam_delay = 0.6
	player.do_action("use")
	pd.inv.remove(ammo, 1)
	var arrow: Dictionary = Data.items[ammo].arrow
	var o := player.cam.global_position
	var d := -player.cam.global_transform.basis.z
	var hit := ray_creature(o, d, 75.0)
	var end := o + d * (float(hit.t) if not hit.is_empty() else 60.0)
	_tracer(o + d * 0.8 + Vector3(0, -0.15, 0), end)
	if not hit.is_empty():
		var c: Creature = hit.c
		var rm := float(Data.items[pd.held_id()].get("rmul", 1.0)) if pd.held_id() != "" else 1.0
		c.on_hit(player.global_position, float(arrow.dmg) * pd.melee_mul() * rm, float(arrow.torpor) * pd.melee_mul() * rm)
	inventory_changed.emit()

func _tracer(a: Vector3, b: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.03, 0.03, 1.0)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.75, 0.5)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = a
	mi.look_at(b, Vector3.UP)
	var tw := create_tween()
	tw.tween_property(mi, "global_position", b, maxf(0.05, a.distance_to(b) / 90.0))
	tw.tween_callback(mi.queue_free)

func _wear_tool() -> void:
	var s: Dictionary = pd.inv.slots[clampi(pd.sel, 0, PlayerData.HOT - 1)]
	if s.is_empty() or not Data.items[s.id].has("dur"):
		return
	s.d = int(s.d) - 1
	if int(s.d) <= 0:
		toast.emit("%s quebrou!" % Data.items[s.id].name, "bad")
		pd.inv.slots[clampi(pd.sel, 0, PlayerData.HOT - 1)] = {}
		_refresh_hand()
	inventory_changed.emit()

func _refresh_hand() -> void:
	var id := pd.held_id()
	player.set_held(str(Data.items[id].get("model", "")) if id != "" and Data.items[id].has("model") else "")
	spy_on = id != "" and bool(Data.items[id].get("spy", false))
	player.cam.fov = 44.0 if spy_on else 72.0
	if id != "" and Data.items[id].has("struct"):
		if build_type != str(Data.items[id].struct):
			begin_build(str(Data.items[id].struct))
	elif build_type != "" and build_type != "__demolish":
		cancel_build()

func select_slot(i: int) -> void:
	pd.sel = clampi(i, 0, PlayerData.HOT - 1)
	_refresh_hand()
	inventory_changed.emit()

func _harvest(i: int) -> void:
	if field.alive[i] == 0:
		return
	var nt: String = Data.NODE_KEYS[field.rtype[i]]
	var nd: Dictionary = Data.nodes[nt]
	var held := pd.held_id()
	var power := 1
	var used_tool := false
	if nt == "rock" and float(field.rscale[i]) >= 0.95 and (held == "" or str(Data.items[held].get("tool", "")) == ""):
		toast.emit("Rocha dura demais para as mãos! Fabrique um machado ou uma picareta.", "bad")
		return
	if nd.tool != "" and held != "" and str(Data.items[held].get("tool", "")) == nd.tool:
		power = int(Data.items[held].power)
		used_tool = true
	var units := mini(power * int(nd.per_hit), field.amount[i])
	var left := pd.inv.add(nd.item, units)
	var got := units - left
	if left > 0:
		toast.emit("Peso máximo! Solte algo do inventário.", "bad")
	var extra_txt := ""
	for k in nd.extra:
		if rng.randf() < float(nd.extra[k]) * (1.0 + 0.4 * (power - 1)):
			if pd.inv.add(k, 1) == 0:
				extra_txt += "  +1 %s" % Data.items[k].name
	if got > 0:
		toast.emit("+%d %s%s" % [got, Data.items[nd.item].name, extra_txt], "item")
		_hit_fx(field.rpos[i] + Vector3(0, 1.4, 0), got, nt)
	field.amount[i] -= units
	if nt == "tree":
		field.shake(i)
		field.thin_to(i, float(field.amount[i]) / maxf(float(nd.amount), 1.0))
		if field.amount[i] <= 0 and player != null:
			field.fell(i, field.rpos[i] - player.global_position)
	if used_tool:
		_wear_tool()
	_gain_xp_quiet(maxi(1, got))
	if field.amount[i] <= 0:
		field.set_alive(i, false)
		field.regrow_at[i] = play_time + float(nd.regrow)
	inventory_changed.emit()

## Feedback ao bater (estilo ARK): número verde flutuante + lascas/folhas.
func _hit_fx(at: Vector3, n: int, nt: String) -> void:
	var lab := Label3D.new()
	lab.text = "+%d" % n
	lab.font_size = 96
	lab.pixel_size = 0.006
	lab.modulate = Color(0.45, 1.0, 0.4)
	lab.outline_modulate = Color(0.0, 0.2, 0.0)
	lab.outline_size = 14
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.position = at
	add_child(lab)
	var tw := lab.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lab, "position:y", at.y + 1.3, 0.9)
	tw.tween_property(lab, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(lab.queue_free)
	var pr := CPUParticles3D.new()
	pr.emitting = true
	pr.one_shot = true
	pr.amount = 12
	pr.lifetime = 0.7
	pr.explosiveness = 1.0
	pr.direction = Vector3.UP
	pr.spread = 70.0
	pr.initial_velocity_min = 2.0
	pr.initial_velocity_max = 4.5
	pr.gravity = Vector3(0, -9.0, 0)
	pr.scale_amount_min = 0.5
	pr.scale_amount_max = 1.0
	var bm := BoxMesh.new()
	bm.size = Vector3(0.09, 0.09, 0.09)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.3, 0.65, 0.2) if nt == "bush" or nt == "reed" else (Color(0.62, 0.45, 0.28) if nt == "tree" else Color(0.6, 0.6, 0.6))
	bm.material = mat
	pr.mesh = bm
	pr.position = at - Vector3(0, 0.5, 0)
	add_child(pr)
	get_tree().create_timer(1.2).timeout.connect(pr.queue_free)

func _tick_regrow(dt: float) -> void:
	_regrow_t += dt
	if _regrow_t < 5.0:
		return
	_regrow_t = 0.0
	for i in field.count:
		if field.alive[i] == 0 and play_time >= field.regrow_at[i]:
			field.amount[i] = int(Data.nodes[Data.NODE_KEYS[field.rtype[i]]].amount)
			field.set_alive(i, true)

func use_press() -> void:
	_use_down = true
	_use_hold = 0.0
	use_action()

func use_release() -> void:
	_use_down = false
	_use_hold = 0.0

func use_action() -> void:
	if dead:
		return
	if player.mount != null:
		dismount()
		return
	# Mapa na mão: USAR sempre abre o mapa, mesmo com árvore/pedra/água na frente
	if pd.held_id() != "" and bool(Data.items.get(pd.held_id(), {}).get("map", false)):
		map_requested.emit()
		return
	var t := find_target()
	if t.is_empty():
		use_item(pd.sel)
		return
	match t.kind:
		"creature": _use_creature(t.obj)
		"bot": talk_request.emit(int(t.id))
		"resource":
			if float(t.dist) < 4.4:
				_harvest(int(t.id))
				player.do_action("use")
		"container": open_container(int(t.id))
		"structure": _use_structure(int(t.id))
		"water": drink()

func drink() -> void:
	pd.water = minf(pd.max_water(), pd.water + 25.0)
	player.do_action("eat")
	toast.emit("Você bebeu água.", "item")
	stats_changed.emit()

func use_item(slot_i: int) -> void:
	var s: Dictionary = pd.inv.slots[slot_i]
	if s.is_empty():
		return
	var d: Dictionary = Data.items[s.id]
	if str(s.id).begins_with("ovo_"):
		place_egg(str(s.id))
	elif bool(d.get("map", false)):
		map_requested.emit()   # USAR com o mapa na mão abre o mapa (antes só funcionava no botão de atacar)
	elif d.has("food"):
		pd.food = minf(pd.max_food(), pd.food + float(d.food))
		pd.water = minf(pd.max_water(), pd.water + float(d.get("water", 0.0)))
		if d.has("heal"):
			pd.hp = minf(pd.max_hp(), pd.hp + float(d.heal))
		if d.has("stam"):
			pd.stam = minf(pd.max_stam(), pd.stam + float(d.stam))
		pd.inv.remove(s.id, 1)
		player.do_action("eat")
		inventory_changed.emit()
		stats_changed.emit()
	elif d.has("heal") or d.has("stam") or d.has("water"):
		pd.hp = minf(pd.max_hp(), pd.hp + float(d.get("heal", 0.0)))
		pd.stam = minf(pd.max_stam(), pd.stam + float(d.get("stam", 0.0)))
		pd.water = minf(pd.max_water(), pd.water + float(d.get("water", 0.0)))
		pd.inv.remove(s.id, 1)
		player.do_action("use")
		toast.emit("Você se curou.", "good")
		inventory_changed.emit()
		stats_changed.emit()
	elif d.has("armor"):
		equip(slot_i)
	elif d.cat == "ferramenta" or d.cat == "arma" or d.cat == "estrutura":
		if slot_i < PlayerData.HOT:
			select_slot(slot_i)
	elif str(s.id).begins_with("sela_"):
		toast.emit("Mire no bicho certo, domado, e use para equipar a sela.", "info")

func equip(slot_i: int) -> void:
	var s: Dictionary = pd.inv.slots[slot_i]
	if s.is_empty() or not Data.items[s.id].has("armor"):
		return
	var sl: String = Data.items[s.id].armor.slot
	var old: String = pd.armor[sl]
	var id: String = s.id
	pd.inv.remove(id, 1)
	pd.armor[sl] = id
	if old != "":
		pd.inv.add(old, 1)
	toast.emit("Equipou %s." % Data.items[id].name, "good")
	inventory_changed.emit()
	stats_changed.emit()

func unequip(sl: String) -> void:
	var id: String = pd.armor[sl]
	if id == "":
		return
	if pd.inv.add(id, 1) > 0:
		toast.emit("Sem espaço no inventário.", "bad")
		return
	pd.armor[sl] = ""
	inventory_changed.emit()
	stats_changed.emit()

func _use_creature(c: Creature) -> void:
	if c.state == Creature.S.DEAD:
		return
	var held := pd.held_id()
	if c.tamed:
		if held.begins_with("sela_") and bool(c.def.mount) and not c.saddled:
			var base := str(c.def.get("base_id", c.def.id))
			if held == "sela_" + base or held == "sela_simples":   # a antiga serve em qualquer um (saves velhos)
				pd.inv.remove(held, 1)
				c.saddled = true
				c.refresh_saddle()
				toast.emit("Sela equipada em %s." % c.cname, "good")
				inventory_changed.emit()
			else:
				toast.emit("Essa sela não serve: %s precisa da Sela de %s." % [c.cname, str(c.def.name)], "warn")
			return
		if c.can_mount() and Vector2(c.position.x - player.global_position.x, c.position.z - player.global_position.z).length() < 5.0 + float(c.def.radius):
			mount(c)
			return
		creature_panel.emit(c)
		return
	if Vector2(c.position.x - player.global_position.x, c.position.z - player.global_position.z).length() > 4.8 + float(c.def.radius):
		toast.emit("Chegue mais perto para alimentar.", "info")
		return
	if c.state == Creature.S.KO:
		creature_panel.emit(c)   # nocauteada: abre o inventário dela (comida e narcobagas), em vez de alimentar uma por vez
		return
	if held == "" or not (c.def.food.has(held) or Data.items[held].has("torpor")):
		toast.emit("Segure uma comida (%s) na barra de atalhos." % ", ".join(c.def.food.map(func(f): return Data.items[f].name)), "info")
		creature_panel.emit(c)
		return
	var r := c.try_feed(held)
	if not r.ok:
		if str(r.msg) != "":
			toast.emit(str(r.msg), "bad")
		return
	if bool(r.get("used", false)):
		pd.inv.remove(held, 1)
		player.do_action("eat")
		inventory_changed.emit()
	if str(r.msg) != "":
		toast.emit(str(r.msg), "item")
	if bool(r.get("done", false)):
		c.complete_tame(pd.pname, -1)
		pd.tames += 1
		_gain_xp(int(60.0 + c.level * 14.0), "Domesticou %s" % str(c.def.name))
		toast.emit("%s domesticado com eficiência %d%% (+%d níveis)!" % [str(c.def.name), int(c.te * 100.0), c.bonus], "good")
		toast.emit("VOCÊ DOMOU: %s!" % str(c.def.name).to_upper(), "big")
		name_request.emit(c)

func mount(c: Creature) -> void:
	player.mount = c
	player.begin_mount()
	c.start_ride(player)
	player.collision_layer = 0
	player.collision_mask = 0
	player.arm.spring_length = 5.5 + float(c.def.height) * 0.9
	player.first_person = false
	player.rig.visible = true
	toast.emit("Montado em %s. [Usar] para desmontar." % c.cname, "info")

func dismount() -> void:
	var c := player.mount
	if c == null:
		return
	var side := Vector3(cos(c.yaw), 0, -sin(c.yaw)) * (float(c.def.radius) + 1.2)
	var p := c.position + side
	p.y = gen.smooth_height(p.x, p.z) + 0.5
	if gen.height_at(p.x, p.z) <= 0.0:
		p = c.position + Vector3(0, 1.0, 0)
	c.end_ride()
	player.mount = null
	player.collision_layer = 2
	player.collision_mask = 5
	player.global_position = p
	player.velocity = Vector3.ZERO
	player.arm.spring_length = 4.4
	player.apply_view()

# ------------------------------------------------------------------ fabricação e engramas
func station_near(kind: String) -> bool:
	if kind == "":
		return true
	for sid in structures:
		var s: Dictionary = structures[sid]
		if Data.structures[s.type].station == kind and (s.pos as Vector3).distance_to(player.global_position) < 7.0 and (kind != "fogueira" or bool(s.get("lit", true))):
			return true
	return false

func can_craft(rid: String) -> String:
	var r := Data.recipe(rid)
	if r.is_empty() or not pd.learned.has(rid):
		return "Engrama não aprendido"
	if not station_near(str(r.station)):
		return "Precisa estar perto de: %s" % {"fogueira": "Fogueira", "bancada": "Bancada", "forja": "Forja de refino"}.get(str(r.station), "Bancada")
	if not pd.inv.has_all(r["in"]):
		return "Faltam ingredientes"
	if queue.size() >= 8:
		return "Fila cheia"
	return ""

func craft(rid: String) -> bool:
	var why := can_craft(rid)
	if why != "":
		toast.emit(why, "bad")
		return false
	var r := Data.recipe(rid)
	pd.inv.take_all(r["in"])
	queue.append({"id": rid, "left": float(r.time) / pd.craft_mul(), "total": float(r.time) / pd.craft_mul()})
	inventory_changed.emit()
	return true

func cancel_craft(i: int) -> void:
	if i < 0 or i >= queue.size():
		return
	var r := Data.recipe(queue[i].id)
	for k in r["in"]:
		pd.inv.add(k, int(r["in"][k]))
	queue.remove_at(i)
	inventory_changed.emit()

func _tick_queue(dt: float) -> void:
	if queue.is_empty():
		return
	queue[0].left -= dt
	if queue[0].left <= 0.0:
		var r := Data.recipe(queue[0].id)
		queue.pop_front()
		var spill := false
		for k in r.out:
			if pd.inv.add(k, int(r.out[k])) > 0:
				spill = true
		if spill:
			_make_container("bag", "Itens fabricados", player.global_position, r.out, 300.0)
			toast.emit("Inventário cheio: itens deixados no chão.", "bad")
		_gain_xp(int(r.xp), "Fabricou %s" % Data.items[r.out.keys()[0]].name)
		inventory_changed.emit()

func learn(id: String) -> void:
	if pd.learn(id):
		toast.emit("Engrama aprendido: %s" % _engram_name(id), "good")
		stats_changed.emit()

func _engram_name(id: String) -> String:
	return str(Data.items[id].name) if Data.items.has(id) else str(Data.structures[id].name)

func alloc_stat(k: String) -> void:
	if pd.do_alloc(k):
		inventory_changed.emit()
		stats_changed.emit()

# ------------------------------------------------------------------ construção
func begin_build(type: String) -> void:
	cancel_build()
	build_type = type
	build_yaw = 0.0
	if type != "__demolish":
		_make_ghost(type)

func cancel_build() -> void:
	build_type = ""
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_ghost_type = ""

func rotate_build() -> void:
	build_yaw = fposmod(build_yaw + PI * 0.5, TAU)

## Modelo de uma construção: voxel pré-assado ou caixas feitas em código (peças novas, def.proc).
func _struct_model(type: String, shadows: bool) -> Node3D:
	var def: Dictionary = Data.structures[type]
	if def.has("proc"):
		return StructModels.build(str(def.proc), def.tint, bool(def.get("metal", false)))
	return VoxelModel.instantiate(def.model, shadows)

func _make_ghost(type: String) -> void:
	_ghost = _struct_model(type, false)
	_ghost_type = type
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.3, 1.0, 0.4, 0.5)
	gm.set_meta("ghost", true)
	for mi in _ghost.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = gm
	add_child(_ghost)

func _ray_ground(maxd: float) -> Vector3:
	var cam := player.cam
	var o := cam.global_position
	var d := -cam.global_transform.basis.z
	var t := 1.0
	while t < maxd:
		var p := o + d * t
		var h := gen.smooth_height(p.x, p.z)
		if p.y <= h + 0.05:
			return Vector3(p.x, h, p.z)
		t += 0.4
	var p2 := o + d * maxd
	return Vector3(p2.x, gen.smooth_height(p2.x, p2.z), p2.z)

func _update_ghost() -> void:
	if _ghost == null:
		return
	var plan := plan_placement(build_type, _ray_ground(15.0), build_yaw)
	build_ok = bool(plan.ok)
	build_why = str(plan.get("why", ""))
	_ghost.position = plan.pos
	_ghost.rotation.y = plan.yaw
	var mi := _ghost.find_children("*", "MeshInstance3D", true, false)
	if mi.size() > 0:
		var gm := (mi[0] as MeshInstance3D).material_override as StandardMaterial3D
		gm.albedo_color = Color(0.3, 1.0, 0.4, 0.5) if build_ok else Color(1.0, 0.3, 0.25, 0.5)

func found_at(x: float, z: float) -> int:
	for sid in structures:
		var s: Dictionary = structures[sid]
		if Data.base_of(s.type) == "fundacao" and absf(s.pos.x - x) < 1.25 and absf(s.pos.z - z) < 1.25:
			return sid
	return -1

func plan_placement(type: String, raw: Vector3, yaw: float, origin: Vector3 = Vector3(-1, -1, -1)) -> Dictionary:
	var def: Dictionary = Data.structures[type]
	var kind: String = def.kind
	var out := {"ok": false, "why": "", "pos": raw, "yaw": yaw}
	var pp := player.global_position if origin.x < 0.0 else origin
	if Vector2(raw.x - pp.x, raw.z - pp.z).length() > 12.0:
		out.why = "Muito longe"
		return out
	if gen.height_at(raw.x, raw.z) <= 0.4:
		out.why = "Precisa de terra firme"
		return out
	match kind:
		"free":
			var y := gen.smooth_height(raw.x, raw.z)
			var fid := found_at(raw.x, raw.z)
			if fid >= 0:
				y = float(structures[fid].pos.y) + 0.3
			else:
				var mn := 1e9
				var mx := -1e9
				for o in [[0.8, 0.8], [-0.8, 0.8], [0.8, -0.8], [-0.8, -0.8]]:
					var h := gen.height_at(raw.x + o[0], raw.z + o[1])
					mn = minf(mn, h)
					mx = maxf(mx, h)
				if mx - mn > 1.01:
					out.why = "Terreno irregular"
					return out
				y = mx
			for sid in structures:
				var s: Dictionary = structures[sid]
				if Data.structures[s.type].kind == "free" and Vector2(s.pos.x - raw.x, s.pos.z - raw.z).length() < 1.4:
					out.why = "Há algo no caminho"
					return out
			out.pos = Vector3(raw.x, y, raw.z)
			out.ok = true
		"foundation":
			var cx := floorf(raw.x / 2.5) * 2.5 + 1.25
			var cz := floorf(raw.z / 2.5) * 2.5 + 1.25
			var mn2 := 1e9
			var mx2 := -1e9
			for o in [[1.1, 1.1], [-1.1, 1.1], [1.1, -1.1], [-1.1, -1.1]]:
				var h2 := gen.height_at(cx + o[0], cz + o[1])
				mn2 = minf(mn2, h2)
				mx2 = maxf(mx2, h2)
			if mn2 <= 0.2:
				out.why = "Perto demais da água"
				return out
			if mx2 - mn2 > 2.0:
				out.why = "Terreno irregular"
				return out
			if found_at(cx, cz) >= 0:
				out.why = "Já existe uma fundação aqui"
				return out
			out.pos = Vector3(cx, mx2, cz)
			out.yaw = 0.0
			out.ok = true
		"wall", "door":
			var best := -1
			var best_edge := -1
			var best_d := 1e9
			var best_pos := Vector3.ZERO
			var best_yaw := 0.0
			for sid in structures:
				var s: Dictionary = structures[sid]
				if Data.base_of(s.type) != "fundacao":
					continue
				for e in 4:
					var dirv: Vector2 = [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)][e]
					var ec := Vector3(s.pos.x + dirv.x * 1.25, s.pos.y + 0.3, s.pos.z + dirv.y * 1.25)
					var dd := Vector2(ec.x - raw.x, ec.z - raw.z).length()
					if dd < best_d and dd < 3.2 and not edges.has("%d:%d" % [sid, e]):
						best_d = dd
						best = sid
						best_edge = e
						best_pos = ec
						best_yaw = 0.0 if e % 2 == 0 else PI * 0.5
			if best < 0:
				out.why = "Precisa de uma borda de fundação livre"
				return out
			out.pos = best_pos
			out.yaw = best_yaw
			out.fid = best
			out.edge = best_edge
			out.ok = true
		"roof":
			var bf := -1
			var bd := 1e9
			for sid in structures:
				var s2: Dictionary = structures[sid]
				if Data.base_of(s2.type) != "fundacao" or roofs.has(sid):
					continue
				var has_wall := false
				for e in 4:
					if edges.has("%d:%d" % [sid, e]):
						has_wall = true
				var dd2 := Vector2(s2.pos.x - raw.x, s2.pos.z - raw.z).length()
				if has_wall and dd2 < bd and dd2 < 4.0:
					bd = dd2
					bf = sid
			if bf < 0:
				out.why = "Precisa de uma fundação com parede"
				return out
			out.pos = Vector3(structures[bf].pos.x, structures[bf].pos.y + 0.3 + 2.6, structures[bf].pos.z)
			out.yaw = 0.0
			out.fid = bf
			out.ok = true
	return out

func confirm_build() -> void:
	if build_type == "":
		return
	if build_type == "__demolish":
		var t := find_target()
		if not t.is_empty() and t.kind == "structure":
			demolish(int(t.id))
		return
	place_structure(build_type, _ray_ground(15.0), build_yaw)

func place_structure(type: String, raw: Vector3, yaw: float) -> bool:
	if pd.held_id() != type:
		toast.emit("Segure o item %s na mão para construir." % Data.structures[type].name, "bad")
		return false
	var plan := plan_placement(type, raw, yaw)
	if not plan.ok:
		toast.emit(str(plan.why), "bad")
		return false
	pd.inv.remove(type, 1)
	var sid := _next_sid
	_next_sid += 1
	_add_structure(sid, type, plan.pos, plan.yaw, int(plan.get("fid", -1)), int(plan.get("edge", -1)), [], -1)
	if type == "cama":
		pd.bed_pos = plan.pos + Vector3(0, 0.5, 0)
		toast.emit("Ponto de reaparecimento definido na cama.", "good")
	_gain_xp_quiet(4)
	if pd.held_id() != type:
		cancel_build()
		_refresh_hand()
	inventory_changed.emit()
	return true

## Construção por sobrevivente (bot): consome o custo bruto do inventário dele; ignora a distância do jogador.
func place_structure_for(inv: Inventory, type: String, raw: Vector3, yaw: float, origin: Vector3, owner: int) -> int:
	var def: Dictionary = Data.structures[type]
	if not inv.has_all(def.cost):
		return -1
	var plan := plan_placement(type, raw, yaw, origin)
	if not plan.ok:
		return -1
	inv.take_all(def.cost)
	var sid := _next_sid
	_next_sid += 1
	_add_structure(sid, type, plan.pos, plan.yaw, int(plan.get("fid", -1)), int(plan.get("edge", -1)), [], owner)
	return sid

func _add_structure(sid: int, type: String, pos: Vector3, yaw: float, fid: int, edge: int, inv_data: Array = [], owner: int = -1) -> void:
	var def: Dictionary = Data.structures[type]
	var node := _build_struct_node(type, pos, yaw)
	_struct_root.add_child(node)
	var rec := {"type": type, "pos": pos, "yaw": yaw, "node": node, "open": false, "cid": -1, "fid": fid, "edge": edge, "owner": owner}
	structures[sid] = rec
	if def.kind == "wall" or def.kind == "door":
		edges["%d:%d" % [fid, edge]] = sid
	elif def.kind == "roof":
		roofs[fid] = sid
	if def.has("container"):
		var cid := _next_cid
		_next_cid += 1
		var inv := Inventory.new(int(def.container), 9999.0)
		if not inv_data.is_empty():
			inv.deserialize(inv_data)
		containers[cid] = {"kind": "chest", "name": str(def.name), "pos": pos, "inv": inv, "node": null, "life": -1.0, "opened": true, "sid": sid}
		rec.cid = cid
	_next_sid = maxi(_next_sid, sid + 1)

func _box_col(parent: Node, size: Vector3, pos: Vector3, nm: String = "") -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	if nm != "":
		cs.name = nm
	parent.add_child(cs)
	return cs

func _build_struct_node(type: String, pos: Vector3, yaw: float) -> Node3D:
	var def: Dictionary = Data.structures[type]
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = yaw
	body.set_meta("struct", true)   # dinos que batem aqui ficam tontos
	var smod := _struct_model(type, bool(GameSession.settings.shadows))
	var is_proc: bool = def.has("proc")
	var tmat := SmoothProps.prop_material()   # madeira/pedra das construções com textura (Leve/Médio/Alto)
	if tmat is ShaderMaterial and not is_proc:
		for n in smod.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).material_override = tmat
	var def_t: Dictionary = Data.structures[type]
	if def_t.has("tint") and not is_proc:   # pedra / metal: cor e brilho próprios
		var tm := StandardMaterial3D.new()
		tm.albedo_color = def_t.tint
		tm.roughness = 0.5 if def_t.get("metal", false) else 0.9
		tm.metallic = 0.7 if def_t.get("metal", false) else 0.0
		for n in smod.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).material_override = tm
	body.add_child(smod)
	match Data.base_of(type):
		"fundacao": _box_col(body, Vector3(2.5, 0.3, 2.5), Vector3(0, 0.15, 0))
		"parede": _box_col(body, Vector3(2.5, 2.6, 0.2), Vector3(0, 1.3, 0))
		"porta":
			_box_col(body, Vector3(0.6, 2.6, 0.2), Vector3(-0.95, 1.3, 0))
			_box_col(body, Vector3(0.6, 2.6, 0.2), Vector3(0.95, 1.3, 0))
			_box_col(body, Vector3(2.5, 0.6, 0.2), Vector3(0, 2.3, 0))
			_box_col(body, Vector3(1.3, 2.0, 0.12), Vector3(0, 1.0, 0), "leaf_col")
		"teto": _box_col(body, Vector3(2.7, 0.2, 2.7), Vector3(0, 0.1, 0))
		"fogueira":
			_box_col(body, Vector3(0.9, 0.4, 0.9), Vector3(0, 0.2, 0))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.3)
			l.light_energy = 1.8
			l.omni_range = 14.0
			l.position = Vector3(0, 1.0, 0)
			l.name = "fire_light"
			body.add_child(l)
			if bool(GameSession.settings.particles) and str(GameSession.settings.quality) != "batata":
				var p := CPUParticles3D.new()
				p.amount = 22
				p.lifetime = 0.8
				p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
				p.emission_sphere_radius = 0.18
				p.direction = Vector3(0, 1, 0)
				p.spread = 14.0
				p.initial_velocity_min = 0.8
				p.initial_velocity_max = 1.8
				p.gravity = Vector3(0, 1.2, 0)
				var bm := BoxMesh.new()
				bm.size = Vector3(0.11, 0.11, 0.11)
				p.mesh = bm
				var pm := StandardMaterial3D.new()
				pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				pm.vertex_color_use_as_albedo = true
				p.material_override = pm
				var gr := Gradient.new()
				gr.colors = PackedColorArray([Color(1.0, 0.85, 0.3, 1.0), Color(1.0, 0.4, 0.1, 0.9), Color(0.5, 0.1, 0.05, 0.0)])
				gr.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
				p.color_ramp = gr
				p.position = Vector3(0, 0.25, 0)
				body.add_child(p)
		"bancada": _box_col(body, Vector3(1.8, 0.95, 0.9), Vector3(0, 0.47, 0))
		"bau": _box_col(body, Vector3(0.9, 0.6, 0.6), Vector3(0, 0.3, 0))
		"vao":
			_box_col(body, Vector3(0.6, 2.6, 0.2), Vector3(-0.95, 1.3, 0))
			_box_col(body, Vector3(0.6, 2.6, 0.2), Vector3(0.95, 1.3, 0))
			_box_col(body, Vector3(2.5, 0.6, 0.2), Vector3(0, 2.3, 0))
		"portal", "portao":
			_box_col(body, Vector3(0.45, 2.6, 0.2), Vector3(-1.025, 1.3, 0))
			_box_col(body, Vector3(0.45, 2.6, 0.2), Vector3(1.025, 1.3, 0))
			_box_col(body, Vector3(2.5, 0.3, 0.2), Vector3(0, 2.45, 0))
			if Data.base_of(type) == "portao":
				_box_col(body, Vector3(1.6, 2.1, 0.12), Vector3(0, 1.05, 0), "leaf_col")
		"janela":
			_box_col(body, Vector3(2.5, 0.9, 0.2), Vector3(0, 0.45, 0))
			_box_col(body, Vector3(2.5, 0.7, 0.2), Vector3(0, 2.25, 0))
			_box_col(body, Vector3(0.55, 1.0, 0.2), Vector3(-0.975, 1.4, 0))
			_box_col(body, Vector3(0.55, 1.0, 0.2), Vector3(0.975, 1.4, 0))
		"pilar": _box_col(body, Vector3(0.4, 2.6, 0.4), Vector3(0, 1.3, 0))
		"rampa", "escada":
			var rc := _box_col(body, Vector3(1.6, 0.15, StructModels.RAMP_LEN), Vector3.ZERO)
			rc.transform = StructModels.ramp_transform()
		"corrimao": _box_col(body, Vector3(2.2, 1.0, 0.12), Vector3(0, 0.5, 0))
		"espinhos": _box_col(body, Vector3(2.2, 0.8, 0.3), Vector3(0, 0.4, 0))
		"lampiao": _box_col(body, Vector3(0.3, 2.4, 0.3), Vector3(0, 1.2, 0))
		"tanque": _box_col(body, Vector3(1.2, 1.0, 1.2), Vector3(0, 0.5, 0))
		"canteiro": _box_col(body, Vector3(1.6, 0.3, 1.6), Vector3(0, 0.15, 0))
		"forja": _box_col(body, Vector3(1.1, 1.0, 1.1), Vector3(0, 0.5, 0))
		"torreta": _box_col(body, Vector3(0.7, 1.0, 0.7), Vector3(0, 0.5, 0))
	return body

func _use_structure(sid: int) -> void:
	var s: Dictionary = structures[sid]
	match Data.base_of(s.type):
		"porta":
			s.open = not s.open
			var mdl: Node3D = (s.node as Node3D).get_child(0)
			var leaf: Node3D = mdl.get_meta("pivots")["leaf"]
			create_tween().tween_property(leaf, "rotation:y", -1.7 if s.open else 0.0, 0.25)
			((s.node as Node3D).get_node("leaf_col") as CollisionShape3D).disabled = s.open
		"bau":
			open_container(int(s.cid))
		"fogueira", "bancada":
			station_used.emit("fogueira" if s.type == "fogueira" else "bancada")
		"forja":
			station_used.emit("forja")
		"torreta":
			open_container(int(s.cid))
		"portao":
			s.open = not s.open
			var mdl2: Node3D = (s.node as Node3D).get_child(0)
			var leaf2: Node3D = mdl2.get_meta("pivots")["leaf"]
			create_tween().tween_property(leaf2, "rotation:y", -1.7 if s.open else 0.0, 0.25)
			((s.node as Node3D).get_node("leaf_col") as CollisionShape3D).disabled = s.open
		"tanque":
			if pd.water >= 99.0:
				toast.emit("Você já está hidratado.", "info")
			else:
				pd.water = minf(100.0, pd.water + 45.0)
				player.do_action("eat")
				toast.emit("Você bebeu água do tanque.", "good")
				stats_changed.emit()
		"canteiro":
			_use_crop(s)
		"cama":
			pd.bed_pos = (s.pos as Vector3) + Vector3(0, 0.5, 0)
			toast.emit("Ponto de reaparecimento definido.", "good")

func demolish(sid: int, silent: bool = false) -> void:
	if not structures.has(sid):
		return
	var s: Dictionary = structures[sid]
	var def: Dictionary = Data.structures[s.type]
	if def.kind == "foundation":
		for e in 4:
			if edges.has("%d:%d" % [sid, e]):
				if not silent:
					toast.emit("Remova as paredes antes da fundação.", "bad")
				return
		if roofs.has(sid):
			if not silent:
				toast.emit("Remova o teto antes da fundação.", "bad")
			return
	if s.cid >= 0 and containers.has(s.cid):
		var inv: Inventory = containers[s.cid].inv
		var items := {}
		for sl in inv.slots:
			if not sl.is_empty():
				items[sl.id] = int(items.get(sl.id, 0)) + int(sl.n)
		if not items.is_empty():
			_make_container("bag", "Itens da caixa", s.pos, items, 300.0)
		containers.erase(s.cid)
	if not silent:
		var left := pd.inv.add(str(s.type), 1) if Data.items.has(str(s.type)) else 1
		if left > 0:
			for k in def.cost:
				pd.inv.add(k, int(int(def.cost[k]) * 0.6))
		else:
			toast.emit("%s recolhido(a) e devolvido(a) à mochila." % str(def.name), "item")
	if def.kind == "wall" or def.kind == "door":
		edges.erase("%d:%d" % [s.fid, s.edge])
	elif def.kind == "roof":
		roofs.erase(s.fid)
	(s.node as Node3D).queue_free()
	structures.erase(sid)
	if not silent:
		inventory_changed.emit()

## Estação (fogueira/bancada) mais perto do jogador (até 7 m); -1 se não houver.
func nearest_station_sid() -> int:
	var best := -1
	var bd := 7.0
	for sid in structures:
		var s: Dictionary = structures[sid]
		if Data.structures[s.type].station == "":
			continue
		var d: float = (s.pos as Vector3).distance_to(player.global_position)
		if d < bd:
			bd = d
			best = int(sid)
	return best

## Liga/desliga a fogueira (apagada não ilumina nem cozinha).
func set_lit(sid: int, on: bool) -> void:
	if not structures.has(sid):
		return
	var s: Dictionary = structures[sid]
	if s.type != "fogueira":
		return
	s.lit = on
	var n: Node3D = s.node
	var l := n.get_node_or_null("fire_light") as OmniLight3D
	if l != null:
		l.visible = on
	for p in n.find_children("*", "CPUParticles3D", true, false):
		(p as CPUParticles3D).emitting = on
	toast.emit("Fogueira %s." % ("acesa" if on else "apagada"), "info")

# ------------------------------------------------------------------ peças que fazem algo sozinhas (v7)
const CROP_SEEDS := ["fruta", "cenoura", "batata_doce", "mejoberry", "amarberry", "azulberry", "tintoberry", "citronal", "cogumelo"]
const CROP_YIELD := {"canteiro_p": 4, "canteiro_m": 8, "canteiro_g": 14}

func _use_crop(s: Dictionary) -> void:
	var yield_n: int = int(CROP_YIELD.get(str(s.type), 4))
	if str(s.get("plant", "")) == "":
		for it in CROP_SEEDS:
			if pd.inv.count(it) > 0:
				pd.inv.remove(it, 1)
				s.plant = it
				s.pt = 0.0
				toast.emit("Plantou %s. Volte em alguns minutos para colher." % str(Data.items[it].name).to_lower(), "good")
				inventory_changed.emit()
				return
		toast.emit("Para plantar, tenha uma fruta, cenoura, batata ou baga na mochila.", "bad")
		return
	var grow := 150.0
	if float(s.get("pt", 0.0)) < grow:
		toast.emit("Ainda crescendo: faltam %d s." % int(grow - float(s.get("pt", 0.0))), "info")
		return
	var it2: String = str(s.plant)
	var got := yield_n + _rng_int(yield_n / 2 + 1)
	pd.inv.add(it2, got)
	pd.inv.add("fibra", 1)
	s.plant = ""
	s.pt = 0.0
	(s.node as Node3D).get_child(0).get_meta("pivots")["crop"].visible = false
	_gain_xp(6, "Colheita")
	toast.emit("Colheu %d de %s." % [got, str(Data.items[it2].name).to_lower()], "good")
	inventory_changed.emit()

func _rng_int(n: int) -> int:
	return randi() % maxi(1, n)

func _tick_structs(dt: float) -> void:
	for sid in structures:
		var s: Dictionary = structures[sid]
		var b := Data.base_of(s.type)
		if b == "canteiro":
			if str(s.get("plant", "")) != "":
				s.pt = float(s.get("pt", 0.0)) + dt
				var crop: Node3D = (s.node as Node3D).get_child(0).get_meta("pivots")["crop"]
				crop.visible = true
				crop.scale.y = clampf(float(s.pt) / 150.0, 0.15, 1.0)
		elif b == "espinhos" or b == "torreta":
			s.t = float(s.get("t", 0.0)) - dt
			if float(s.t) > 0.0:
				continue
			s.t = 0.5 if b == "espinhos" else 1.4
			var sp: Vector3 = s.pos
			var best: Creature = null
			var bd := 24.0 if b == "torreta" else 1.7
			for cid in creatures:
				var c: Creature = creatures[cid]
				if c == null or not is_instance_valid(c) or c.hp <= 0.0 or c.tamed:
					continue
				if b == "torreta" and c.cat != "aggr":
					continue
				var dd := Vector2(c.global_position.x - sp.x, c.global_position.z - sp.z).length()
				if dd < bd:
					bd = dd
					best = c
			if best == null:
				continue
			if b == "espinhos":
				best.on_hit(sp, 7.0, 0.0)
			else:
				var ci: int = int(s.cid)
				if not containers.has(ci):
					continue
				var inv: Inventory = containers[ci].inv
				var ammo := ""
				for aid in Data.item_ids:
					var ai: Dictionary = Data.items[aid]
					if ai.has("arrow") and str(ai.get("akind", "arrow")) == "arrow" and inv.count(aid) > 0:
						ammo = aid
						break
				if ammo == "":
					continue
				inv.remove(ammo, 1)
				best.on_hit(sp, float(Data.items[ammo].arrow.dmg) * 1.1, float(Data.items[ammo].arrow.torpor))
				var gun: Node3D = (s.node as Node3D).get_child(0).get_meta("pivots")["gun"]
				var dirv: Vector3 = best.global_position - sp
				gun.rotation.y = atan2(dirv.x, dirv.z) - (s.node as Node3D).rotation.y

# ------------------------------------------------------------------ inventário da criatura nocauteada (doma estilo ARK)
func ko_accepts(c: Creature, id: String) -> bool:
	if not Data.items.has(id):
		return false
	return c.def.food.has(id) or (Data.items[id].has("torpor") and not Data.items[id].has("arrow"))

func creature_inv(c: Creature) -> Inventory:
	if c.inv == null:
		c.inv = Inventory.new(24 if c.tamed else 12, 99999.0)
	elif c.tamed and c.inv.size < 24:   # domada: ganha mochila grande (o que já estava dentro continua)
		var old_inv := c.inv
		c.inv = Inventory.new(24, 99999.0)
		for sl in old_inv.slots:
			if not sl.is_empty():
				c.inv.add(str(sl.id), int(sl.n))
	return c.inv

## Guarda na criatura domada (qualquer item, até o limite de peso de carga dela).
func store_put(c: Creature, id: String, n: int) -> int:
	if not c.tamed:
		return 0
	var inv := creature_inv(c)
	var give := mini(n, pd.inv.count(id))
	var room := maxi(0, int((float(c.carry()) - inv.weight()) / maxf(0.01, float(Data.items[id].get("w", 0.1)))))
	give = mini(give, room)
	if give <= 0:
		toast.emit("%s não aguenta mais peso (carga %d)." % [c.cname, c.carry()], "warn")
		return 0
	var before := inv.count(id)
	inv.add(id, give)
	var moved := inv.count(id) - before
	if moved > 0:
		pd.inv.remove(id, moved)
		inventory_changed.emit()
	return moved

## Passa até n itens da mochila do jogador para o inventário da criatura; devolve quantos passaram.
func ko_put(c: Creature, id: String, n: int) -> int:
	if not ko_accepts(c, id):
		toast.emit("%s não aceita isso." % str(c.def.name), "bad")
		return 0
	var inv := creature_inv(c)
	var give := mini(n, pd.inv.count(id))
	if give <= 0:
		return 0
	var before := inv.count(id)
	inv.add(id, give)
	var moved := inv.count(id) - before
	if moved > 0:
		pd.inv.remove(id, moved)
		inventory_changed.emit()
	return moved

func ko_take(c: Creature, id: String) -> void:
	var inv := creature_inv(c)
	var n := inv.count(id)
	if n <= 0:
		return
	var before := pd.inv.count(id)
	pd.inv.add(id, n)
	var back := pd.inv.count(id) - before
	if back > 0:
		inv.remove(id, back)
		inventory_changed.emit()

## "Forçar": alimenta agora com um item da mochila (comida ou narcobaga), sem esperar a criatura comer sozinha.
func ko_force(c: Creature, id: String) -> void:
	if pd.inv.count(id) <= 0 or c.state != Creature.S.KO:
		return
	if c.def.food.has(id):
		c.feed_cd = 0.0
	var r := c.try_feed(id)
	if not r.ok:
		if str(r.msg) != "":
			toast.emit(str(r.msg), "bad")
		return
	pd.inv.remove(id, 1)
	player.do_action("eat")
	inventory_changed.emit()
	if str(r.msg) != "":
		toast.emit(str(r.msg), "item")
	if bool(r.get("done", false)):
		_finish_tame(c)

func _finish_tame(c: Creature) -> void:
	c.complete_tame(pd.pname, -1)
	pd.tames += 1
	_gain_xp(int(60.0 + c.level * 14.0), "Domesticou %s" % str(c.def.name))
	toast.emit("%s domesticado com eficiência %d%% (+%d níveis)!" % [str(c.def.name), int(c.te * 100.0), c.bonus], "good")
	toast.emit("VOCÊ DOMOU: %s!" % str(c.def.name).to_upper(), "big")
	name_request.emit(c)

## A criatura nocauteada come sozinha o que está no inventário dela: narcobaga quando o torpor cai, comida no ritmo da espécie.
func _tick_ko_inventories(dt: float) -> void:
	for cid in creatures:
		var c: Creature = creatures[cid]
		if c == null or not is_instance_valid(c) or c.tamed or c.state != Creature.S.KO or c.inv == null:
			continue
		c.ko_t -= dt
		c.ko_eat_t -= dt
		if c.ko_t > 0.0:
			continue
		c.ko_t = 1.0
		if c.torpor < c.torpor_max * 0.4:
			for sl in c.inv.slots:
				if not sl.is_empty() and Data.items[str(sl.id)].has("torpor") and not Data.items[str(sl.id)].has("arrow"):
					var idn := str(sl.id)
					c.inv.remove(idn, 1)
					c.try_feed(idn)
					break
		if c.ko_eat_t <= 0.0:
			for sl2 in c.inv.slots:
				if not sl2.is_empty() and c.def.food.has(str(sl2.id)):
					var idf := str(sl2.id)
					c.inv.remove(idf, 1)
					c.feed_cd = 0.0
					var r := c.try_feed(idf)
					c.ko_eat_t = maxf(2.0, float(c.def.interval))
					if bool(r.get("done", false)):
						_finish_tame(c)
					break

func _tick_fx(_dt: float) -> void:
	for sid in structures:
		var s: Dictionary = structures[sid]
		if s.type == "fogueira" and bool(s.get("lit", true)):
			var l := (s.node as Node3D).get_node_or_null("fire_light") as OmniLight3D
			if l != null:
				l.light_energy = 1.7 + sin(play_time * 14.0 + sid) * 0.25 + sin(play_time * 23.0) * 0.15
	for cid in containers:
		var c: Dictionary = containers[cid]
		var b: Node3D = c.get("beam", null)
		if b != null and is_instance_valid(b):
			b.scale = Vector3(1.0 + 0.12 * sin(play_time * 3.0), 1.0, 1.0 + 0.12 * sin(play_time * 3.0))

# ------------------------------------------------------------------ contêineres e suprimentos
func _make_container(kind: String, nm: String, pos: Vector3, items: Dictionary, life: float, y_override: float = -9999.0) -> int:
	var cid := _next_cid
	_next_cid += 1
	var inv := Inventory.new(30, 99999.0)
	for k in items:
		inv.add(k, int(items[k]))
	var node := VoxelModel.instantiate("crate" if kind == "crate" else "bag", false)
	var gy := gen.smooth_height(pos.x, pos.z)
	var py := y_override if y_override > -9000.0 else maxf(gy, 0.0)
	node.position = Vector3(pos.x, py - 0.05, pos.z)
	node.rotation.y = rng.randf() * TAU
	_cont_root.add_child(node)
	for gi_ in node.find_children("*", "GeometryInstance3D", true, false):
		gi_.visibility_range_end = 90.0   # caixa/saco longe não é desenhado (o facho de luz continua)
	if node is GeometryInstance3D:
		node.visibility_range_end = 260.0
	var rec := {"kind": kind, "name": nm, "pos": Vector3(pos.x, py, pos.z), "inv": inv, "node": node, "life": life, "opened": kind != "crate"}
	if kind == "crate":
		var beam := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.45
		cm.bottom_radius = 0.45
		cm.height = 80.0
		cm.radial_segments = 5
		cm.rings = 0
		beam.mesh = cm
		var bm := StandardMaterial3D.new()
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.albedo_color = Color(0.4, 0.9, 1.0, 0.35)
		bm.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam.material_override = bm
		beam.position = Vector3(0, 40.0, 0)
		beam.visibility_range_end = 260.0
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(beam)
		rec["beam"] = beam
	containers[cid] = rec
	return cid

func _crate_loot() -> Dictionary:
	var loot := {"madeira": rng.randi_range(20, 45), "pedra": rng.randi_range(15, 35), "fibra": rng.randi_range(20, 40), "fruta": rng.randi_range(4, 10),
		"carne_assada": rng.randi_range(3, 6), "narcobaga": rng.randi_range(5, 12), "corda": rng.randi_range(1, 4), "tocha": 1, "bandagem": rng.randi_range(1, 4)}
	if rng.randf() < 0.6:
		loot["machado_pedra"] = 1
	if rng.randf() < 0.6:
		loot["picareta_pedra"] = 1
	if rng.randf() < 0.5:
		loot["lanca"] = 1
	if rng.randf() < 0.3:
		loot["clava"] = 1
	if rng.randf() < 0.25 and not Data.saddle_ids.is_empty():
		loot[Data.saddle_ids[rng.randi() % Data.saddle_ids.size()]] = 1
	return loot

func spawn_crate_near(center: Vector3, mind: float, maxd: float) -> void:
	var p := gen.random_land_point(rng, [], center, maxd, mind)
	if p.x >= 0.0:
		_make_container("crate", "Caixa de suprimentos", p, _crate_loot(), -1.0)

func _tick_drops(dt: float) -> void:
	_drop_t -= dt
	if _drop_t <= 0.0:
		_drop_t = rng.randf_range(540.0, 840.0)
		var n := 0
		for cid in containers:
			if containers[cid].kind == "crate":
				n += 1
		if n < 3:
			spawn_crate_near(player.global_position, 90.0, 260.0)
			toast.emit("Uma caixa de suprimentos caiu! Procure o feixe de luz azul (mapa: M).", "good")

func _tick_containers(dt: float) -> void:
	var rm := []
	for cid in containers:
		var c: Dictionary = containers[cid]
		if c.kind == "chest":
			continue
		if float(c.life) > 0.0:
			c.life = float(c.life) - dt
			if float(c.life) <= 0.0:
				rm.append(cid)
	for cid in rm:
		_remove_container(cid)

func _remove_container(cid: int) -> void:
	if not containers.has(cid):
		return
	var n: Node = containers[cid].get("node", null)
	if n != null and is_instance_valid(n) and containers[cid].kind != "chest":
		n.queue_free()
	containers.erase(cid)

func open_container(cid: int) -> void:
	if not containers.has(cid):
		return
	var c: Dictionary = containers[cid]
	if c.kind == "crate" and not c.opened:
		c.opened = true
		pd.eng_pts += 3
		_gain_xp(120, "Caixa de suprimentos")
		toast.emit("+3 pontos de engrama (nota do explorador).", "good")
		var b: Node3D = c.get("beam", null)
		if b != null:
			b.queue_free()
			c.erase("beam")
	container_opened.emit(cid)

func close_container(cid: int) -> void:
	if containers.has(cid):
		var c: Dictionary = containers[cid]
		if c.kind != "chest":
			var empty := true
			for s in (c.inv as Inventory).slots:
				if not s.is_empty():
					empty = false
			if empty:
				_remove_container(cid)

func move_item(src: Inventory, slot_i: int, dst: Inventory, n: int = -1) -> void:
	var st := src.take_slot(slot_i, n)
	if st.is_empty():
		return
	var left := dst.add(st.id, int(st.n))
	if left > 0:
		src.add(st.id, left)
		toast.emit("Sem espaço ou peso máximo.", "bad")
	_refresh_hand()
	inventory_changed.emit()

func drop_item(slot_i: int) -> void:
	var st := pd.inv.take_slot(slot_i)
	if st.is_empty():
		return
	_make_container("bag", "Itens soltos", player.global_position + Vector3(sin(player.rig.rotation.y), 0, cos(player.rig.rotation.y)) * 1.2, {st.id: int(st.n)}, 600.0)
	_refresh_hand()
	inventory_changed.emit()

# ------------------------------------------------------------------ comandos de criatura
func set_follow(c: Creature, f: bool) -> void:
	c.set_follow(f)
	toast.emit("%s: %s." % [c.cname, "seguindo você" if f else "esperando aqui"], "info")

func rename_creature(c: Creature, n: String) -> void:
	c.rename(n)

func get_map_markers() -> Dictionary:
	var out := {"tamed": [], "crates": [], "beds": [], "mates": bots.mates() if bots != null else [], "obelisk": obelisk_pos, "obelisks": obelisks}
	for id in creatures:
		var c: Creature = creatures[id]
		if c.tamed:
			out.tamed.append(c.position)
	for cid in containers:
		var ct: Dictionary = containers[cid]
		if ct.kind == "crate" and not ct.opened:
			out.crates.append(ct.pos)
	if pd.bed_pos.x >= 0.0:
		out.beds.append(pd.bed_pos)
	return out

# ------------------------------------------------------------------ salvamento
func serialize() -> Dictionary:
	var rdead := []
	var rpart := []
	for i in field.count:
		if field.alive[i] == 0:
			rdead.append([i, maxf(0.0, field.regrow_at[i] - play_time)])
		elif field.amount[i] < int(Data.nodes[Data.NODE_KEYS[field.rtype[i]]].amount):
			rpart.append([i, field.amount[i]])
	var rl := []
	for rid in recs:
		var r: Dictionary = recs[rid]
		if r.node != null and is_instance_valid(r.node):
			(r.node as Creature).sync_rec()
		var e := r.duplicate()
		e.erase("node")
		e.pos = [r.pos.x, r.pos.y, r.pos.z]
		e.home = [r.home.x, r.home.y, r.home.z]
		rl.append(e)
	var st := []
	for sid in structures:
		var s: Dictionary = structures[sid]
		var e2 := {"type": s.type, "pos": [s.pos.x, s.pos.y, s.pos.z], "yaw": s.yaw, "open": s.open, "edge": s.edge, "fsid": s.fid, "sid": sid, "owner": s.get("owner", -1), "lit": s.get("lit", true), "plant": s.get("plant", ""), "pt": s.get("pt", 0.0)}
		if s.cid >= 0 and containers.has(s.cid):
			e2["inv"] = (containers[s.cid].inv as Inventory).serialize()
		st.append(e2)
	var ct := []
	for cid in containers:
		var c2: Dictionary = containers[cid]
		if c2.kind == "chest":
			continue
		var items := {}
		for sl in (c2.inv as Inventory).slots:
			if not sl.is_empty():
				items[sl.id] = int(items.get(sl.id, 0)) + int(sl.n)
		ct.append({"kind": c2.kind, "name": c2.name, "pos": [c2.pos.x, c2.pos.y, c2.pos.z], "items": items, "life": c2.life, "opened": c2.opened})
	return {"save_version": GameSession.SAVE_VERSION, "game_version": GameSession.GAME_VERSION, "seed": seed_, "tod": tod, "day": day, "weather": weather, "play_time": play_time,
		"player": pd.serialize(), "player_pos": [player.global_position.x, player.global_position.y, player.global_position.z], "yaw": player.yaw,
		"res_dead": rdead, "res_part": rpart, "recs": rl, "next_rid": _next_rid, "isl": unlocked_islands.keys(), "fog": Marshalls.raw_to_base64(fog), "structures": st, "containers": ct, "next_sid": _next_sid, "queue": queue.duplicate(true),
		"bots": bots.serialize() if bots != null else {}}

func save_game() -> bool:
	if showcase or dead:
		return false
	var ok := SaveManager.save(slot, serialize())
	toast.emit("Jogo salvo." if ok else "Falha ao salvar!", "info" if ok else "bad")
	return ok

func _restore_basic(d: Dictionary) -> void:
	tod = float(d.get("tod", 8.0))
	day = int(d.get("day", 1))
	weather = int(d.get("weather", 0))
	play_time = float(d.get("play_time", 0.0))
	pd.deserialize(d.get("player", {}))
	queue = d.get("queue", [])
	for q in queue:
		q["left"] = float(q.left)
		q["total"] = float(q.total)
	sky.set_weather(weather)
	_refresh_hand()

func _restore_world(d: Dictionary) -> void:
	for e in d.get("res_dead", []):
		var i := int(e[0])
		field.set_alive(i, false)
		field.regrow_at[i] = play_time + float(e[1])
	for e in d.get("res_part", []):
		field.amount[int(e[0])] = int(e[1])
	for e in d.get("structures", []):
		var pp: Array = e.pos
		var sid := int(e.get("sid", _next_sid))
		_add_structure(sid, str(e.type), Vector3(float(pp[0]), float(pp[1]), float(pp[2])), float(e.yaw), int(e.get("fsid", -1)), int(e.get("edge", -1)), e.get("inv", []), int(e.get("owner", -1)))
		if str(e.get("plant", "")) != "":
			structures[sid].plant = str(e.plant)
			structures[sid].pt = float(e.get("pt", 0.0))
		if str(e.type) == "fogueira" and not bool(e.get("lit", true)):
			structures[sid].lit = false
			var nn: Node3D = structures[sid].node
			var ll := nn.get_node_or_null("fire_light") as OmniLight3D
			if ll != null:
				ll.visible = false
			for fp in nn.find_children("*", "CPUParticles3D", true, false):
				(fp as CPUParticles3D).emitting = false
		if bool(e.get("open", false)):
			_use_structure(sid)
	_next_sid = maxi(_next_sid, int(d.get("next_sid", 1)))
	for e in d.get("containers", []):
		var pp2: Array = e.pos
		var cid := _make_container(str(e.kind), str(e.name), Vector3(float(pp2[0]), float(pp2[1]), float(pp2[2])), e.items, float(e.life))
		containers[cid].opened = bool(e.opened)
		if bool(e.opened) and containers[cid].has("beam"):
			containers[cid].beam.queue_free()
			containers[cid].erase("beam")
	for n_isl in d.get("isl", ["The Island"]):
		unlocked_islands[str(n_isl)] = true
	if d.has("fog"):
		fog = Marshalls.base64_to_raw(str(d.fog))
	for e in d.get("recs", []):
		if not Data.species.has(str(e.sid)):
			continue
		# mundo antigo: bichos selvagens sem modelo realista (.glb) somem; os domados continuam
		if not bool(e.get("tamed", false)) and not GlbModel.has(str(Data.species[str(e.sid)].get("base_id", str(e.sid)))):
			continue
		var p3: Array = e.pos
		var h3: Array = e.get("home", e.pos)
		var r := spawn_rec(str(e.sid), int(e.lvl), Vector3(float(p3[0]), float(p3[1]), float(p3[2])), str(e.zone))
		for k in ["hp", "tor", "bonus", "fed", "te", "yaw"]:
			r[k] = float(e.get(k, r[k]))
		r.bonus = int(e.get("bonus", 0))
		r.fed = int(e.get("fed", 0))
		r.tamed = bool(e.get("tamed", false))
		r.name = str(e.get("name", ""))
		r.owner = int(e.get("owner", -2))
		r.follow = bool(e.get("follow", true))
		r.saddle = bool(e.get("saddle", false))
		r.ko = bool(e.get("ko", false))
		r.pts = e.get("pts", {})
		r.home = Vector3(float(h3[0]), float(h3[1]), float(h3[2]))
	_next_rid = maxi(_next_rid, int(d.get("next_rid", 1)))
	if bots != null:
		bots.restore(d.get("bots", {}))
	_refresh_hand()


# ------------------------------------------------------------------ bichos de ÁGUA (zona "MAR")
## Nascem em água funda (qualquer ilha/oceano, o mapa novo também serve). Mais comuns os pequenos, raros os gigantes.
const AQUATIC_CAP := 18
func aquatic_count() -> int:
	var n := 0
	for rid in recs:
		if recs[rid].zone == "MAR" and not recs[rid].tamed:
			n += 1
	return n

func _fill_aquatic(initial: bool) -> void:
	var ids: Array = []
	var weights: Array = []
	for sid in Data.species_ids:
		var d: Dictionary = Data.species[sid]
		if bool(d.get("aquatic", false)) and GlbModel.has(str(sid)):
			ids.append(sid)
			weights.append(5.0 - float(d.power) * 0.7)
	if ids.is_empty():
		return
	var guard := 0
	while aquatic_count() < AQUATIC_CAP and guard < 200:
		guard += 1
		var x := rng.randf_range(20.0, WorldGen.WORLD - 20.0)
		var z := rng.randf_range(20.0, WorldGen.WORLD - 20.0)
		if gen.height_at(x, z) > WorldGen.WATER_Y - 2.4:
			continue
		if not initial and Vector2(x - player.global_position.x, z - player.global_position.z).length() < 130.0:
			continue
		if Vector2(x - spawn_pos.x, z - spawn_pos.z).length() < 160.0:
			continue   # praia de partida segura
		var tot := 0.0
		for w in weights:
			tot += float(w)
		var r := rng.randf() * tot
		var pick: String = str(ids[0])
		for k in ids.size():
			r -= float(weights[k])
			if r <= 0.0:
				pick = str(ids[k])
				break
		var d: Dictionary = Data.species[pick]
		var lv := clampi(int(lerpf(int(d.lvl[0]), int(d.lvl[1]), pow(rng.randf(), 1.5))), int(d.lvl[0]), int(d.lvl[1]))
		spawn_rec(pick, lv, Vector3(x, gen.height_at(x, z), z), "MAR")
