class_name BotManager
extends RefCounted
## Sobreviventes autônomos: coletam, fabricam, se armam, caçam, domam, constroem casas e formam tribos — mesmo longe do jogador.
## Longe: simulação abstrata (passos de ~1 s). Perto: o mesmo cérebro com passos por quadro + corpo animado.

const NAMES := ["Lúcia", "Caio", "Carla", "Diego", "Elisa", "Fabio", "Gabi", "Hugo", "Iara", "João", "Karen", "Lucas", "Marina", "Nando", "Olga", "Paulo", "Rita", "Samuel", "Tânia", "Vítor"]
const TRIBE_NAMES := ["Fênix", "Corvos", "Lobos", "Raízes", "Estrelas", "Pedra Viva", "Maré", "Brasas"]
const SPEED := 4.4
const PTRIBE := -100
const PH_PREP := 1
const PH_TAME := 2
const PH_PEN := 3
const PH_FLY := 4
const PH_SEEK := 5
const PH_WAIT := 6
const PH_DONE := 7
const PH_SADDLE := 8
const FLYERS := ["pteranodon", "tapejara"]
const FLYERS_PREF := {0: ["tapejara", "pteranodon"], 1: ["pteranodon", "tapejara"]}
var w: World
var bots: Array = []
var tribes := {}
var water_spots := PackedVector3Array()
var _next_id := 0
var _next_tribe := 0
var _soc_t := 0.0
var journal: Array = []
var _hv_acc := {}
var _rng := RandomNumberGenerator.new()

func setup(world: World) -> void:
	w = world
	_rng.seed = w.seed_ + 77
	var step := 10.0
	var n := int(WorldGen.WORLD / step)
	for j in n:
		for i in n:
			var x := (i + 0.5) * step
			var z := (j + 0.5) * step
			var h := w.gen.height_at(x, z)
			if h > 0.2 and h < 2.0 and (w.gen.height_at(x + 6.0, z) <= 0.0 or w.gen.height_at(x - 6.0, z) <= 0.0 or w.gen.height_at(x, z + 6.0) <= 0.0 or w.gen.height_at(x, z - 6.0) <= 0.0):
				water_spots.append(Vector3(x, h, z))

func create_new(n: int, minutes: float) -> void:
	var placed := []
	for i in n:
		var p := Vector3(-1, -1, -1)
		for k in 40:
			var q := w.gen.random_land_point(_rng, [WorldGen.Biome.FOREST, WorldGen.Biome.MEADOW, WorldGen.Biome.REDWOOD, WorldGen.Biome.PLATEAU], w.spawn_pos, 900.0, 170.0)
			if q.x < 0.0:
				continue
			var okp := true
			for o in placed:
				if Vector2(q.x - o.x, q.z - o.z).length() < 140.0:
					okp = false
			if okp:
				p = q
				break
		if p.x < 0.0:
			p = w.gen.random_land_point(_rng, [], w.spawn_pos, 900.0, 120.0)
		placed.append(p)
		bots.append(_new_bot(p))
	if minutes > 0.0:
		await presim(minutes)

func _new_bot(p: Vector3) -> Dictionary:
	var b := {"id": _next_id, "name": NAMES[_next_id % NAMES.size()], "tribe": -1, "pos": p, "yaw": _rng.randf() * TAU, "hp": 100.0, "hpmax": 100.0, "food": 90.0, "water": 90.0, "level": 1, "xp": 0,
		"inv": Inventory.new(30, 400.0), "armor": {"head": 0, "chest": 0, "legs": 0, "feet": 0}, "has_axe": false, "has_pick": false, "weapon": "", "goal": "idle", "tpos": p, "tres": -1, "trec": -1,
		"act_t": 0.0, "base": Vector3(-1, -1, -1), "bpl": [], "bidx": 0, "bdone": false, "bfail": 0, "pets": [], "respawn_in": -1.0, "sleeping": false, "speed": 0.0, "acc": 0.0, "think_t": 0.0, "flee_t": 0.0,
		"stuck": 0.0, "social": _rng.randf() < 0.85, "trust": 0, "joined": false, "cmd": "", "seeker": _next_id <= 0, "genius": false, "phase": 0, "pen": Vector3(-1, -1, -1), "pen_n": 0, "pen_done": false, "mission": "", "tame_req": "", "ks": "", "offer": -1, "say_t": 0.0, "talk_t": 0.0, "met": 0, "wait_t": 0.0, "refused": 0, "stay_pos": Vector3.ZERO, "pen_fail": 0, "pet_rid": -1, "detour": 0.0, "age": 0.0, "love": 0, "said": [], "hurry": false, "pts": 0, "attr": {"hp": 0, "melee": 0, "speed": 0, "weight": 0}, "built_t": 0.0, "walked": 0.0, "last_label": "", "know": 0, "flags": {}, "born": false, "story_t": 0.0, "recent": [], "actor": null, "fx": "", "fx_t": 0.0, "want": "", "feed_t": 0.0, "hunts": 0, "label": "Explorando"}
	_next_id += 1
	return b

func _stamp() -> String:
	var tod := fposmod(w.tod, 24.0)
	return "Dia %d %02d:%02d" % [w.day, int(tod), int((tod - floorf(tod)) * 60.0)]

func _entry(kind: String, text: String) -> void:
	journal.append("%s|%s|%s" % [kind, _stamp(), text])
	if journal.size() > 2000:
		journal.pop_front()

func _vis(b: Dictionary) -> bool:
	return int(b.id) == 0

func _log(b: Dictionary, text: String) -> void:
	if _vis(b):
		_entry("A", text)

func _thought(b: Dictionary, text: String) -> void:
	if _vis(b):
		_entry("T", text)

func _search(b: Dictionary, q: String, res: String) -> void:
	if _vis(b):
		_entry("S", "Pesquisou: \"%s\"" % q)
		_entry("S", "Resultado: %s" % res)

func _once(b: Dictionary, key: String) -> bool:
	var f: Dictionary = b.flags
	if f.has(key):
		return false
	f[key] = true
	return true

## Roteiro da Ana: nasce sem saber nada, pesquisa, descobre que está num jogo inspirado em ARK e vai evoluindo.
const RESEARCH := [
	[30.0, 1, "como sobreviver num mundo pré-histórico", "Preciso de água, comida, abrigo e ferramentas. Madeira, pedra e fibra se pegam de árvores, rochas e plantas.", "Achei! Vou coletar materiais e fazer um machado e uma picareta."],
	[150.0, 2, "como fazer armas e armaduras com fibra e couro", "Lança de pedra, roupas de fibra e, depois, couro de animais caçados.", "Preciso me proteger dos bichos. Vou fazer uma lança e roupas."],
	[300.0, 3, "como construir uma casa com cama e fogueira", "Fundação, paredes, teto, porta, cama e fogueira. Tudo se faz com madeira e fibra.", "Vou construir um abrigo perto da água."],
	[480.0, 4, "Ark Survival Evolved como domar dinossauros", "Jogo de sobrevivência: dinos se domam com flechas narcóticas e comida. Existe um JOGADOR controlando um sobrevivente.", "Espera... eu estou DENTRO de um jogo inspirado em ARK?! E tem um jogador por aí! Vou me preparar: arco, flechas narcóticas, domar um dino e depois procurar o jogador."],
]
const EXTRA_RESEARCH := [
	[70.0, "diferença entre dinossauro carnívoro e herbívoro", "Carnívoros caçam; herbívoros pastam e só reagem se atacados. Dá pra distinguir pelo comportamento."],
	[220.0, "como domar um animal sem matá-lo", "Existe o torpor: nocautear o bicho e alimentá-lo enquanto dorme. Parece que é assim que se doma."],
	[390.0, "o que é a barra de peso e por que eu fico lenta", "Carregar demais reduz a velocidade. Guardar coisas em caixas resolve."],
	[560.0, "como funciona o ciclo de dia e noite neste jogo", "Os dias passam rápido. Fogueira e casa protegem do frio e dos predadores noturnos."],
	[700.0, "o que é um jogador em Ark", "Um jogador controla um sobrevivente de verdade. Alguns montam tribos e dividem tudo."],
]

const T_HUNGRY := ["Meu estômago está roncando alto...", "Se eu não comer logo vou desmaiar.", "Fome! Qualquer coisa serve... menos areia.", "Será que aquela frutinha é segura?", "Um bifinho agora seria a salvação."]
const T_THIRST := ["Que sede... minha boca está seca.", "Preciso achar água doce logo.", "O som de água por perto seria música.", "Beber água nunca foi tão importante."]
const T_HURT := ["Estou machucada. Preciso me cuidar.", "Cada passo dói. Um descanso cairia bem.", "Se eu levar mais um golpe, acabou.", "Preciso de um lugar seguro pra me recuperar."]
const T_DAWN := ["O sol nasceu! Gosto desse brilho dourado.", "Mais um dia. Vamos ver o que a ilha me reserva.", "Manhã... os bichos acordam também."]
const T_DAY := ["O céu está lindo hoje.", "Dia perfeito pra explorar.", "Dá pra ver longe daqui. A ilha é enorme!", "Meu sol, minha sombra... e meus problemas."]
const T_DUSK := ["O sol está caindo. Hora de pensar em abrigo.", "Entardecer bonito, mas a noite vem aí.", "Logo vai escurecer. Preciso de fogueira."]
const T_NIGHT := ["Está tão escuro... qualquer barulho me assusta.", "Ouço algo andando lá fora.", "As estrelas são lindas. Mas eu queria estar dentro de casa.", "À noite os predadores caçam. Fique quieta, Lúcia."]
const T_RAIN := ["Está chovendo. A água escorre por tudo.", "Chuva... pelo menos não preciso procurar água.", "Cheiro de terra molhada. Até que é bom."]
const T_BIOME := {
	"BEACH": ["A areia é quentinha. Dá vontade de ficar.", "Ouço as ondas. Parece um lugar de férias... com dinossauros.", "Caranguejos? Não, só pegadas estranhas."],
	"FOREST": ["Árvores por todo lado. Madeira de sobra!", "A mata é fechada. Algo pode estar escondido.", "Esse cheiro de folha é relaxante."],
	"MEADOW": ["Campo aberto: dá pra ver os bichos de longe.", "A grama balança com o vento.", "Tem flores de todas as cores aqui."],
	"REDWOOD": ["Essas sequoias são gigantes! Parecem pilares do céu.", "Aqui embaixo é sombra e silêncio.", "Árvores desse tamanho dariam madeira pra uma cidade."],
	"SWAMP": ["O pântano fede... e algo se mexe na água.", "Cada passo afunda. Não gosto daqui.", "Mosquitos! Isso também existe aqui?"],
	"SNOW": ["Está congelando! Preciso de roupas melhores.", "A neve range sob os pés.", "Quanto mais frio, mais devagar eu penso."],
	"ROCK": ["Rochas por todo lado. Boa fonte de pedra.", "O chão é duro. Cuidado com as quedas.", "As montanhas parecem tocar as nuvens."],
	"VOLCANIC": ["O chão aqui é quente... e escuro. Vulcão por perto!", "Cheiro de enxofre. Melhor não ficar muito tempo.", "Cinza no ar. Isso aqui é perigoso."],
	"PLATEAU": ["Do alto dá pra ver quase tudo.", "Um planalto! Bom lugar pra construir."],
}
const T_GOAL := {
	"gather": ["Mais um pouco de %s e eu tenho o suficiente.", "Coletar %s é cansativo, mas necessário.", "Quanto mais %s, melhor eu me preparo."],
	"build": ["Cada peça da casa me deixa mais segura.", "Martelando... quase um lar!", "Um abrigo de verdade. Nunca tive um."],
	"hunt": ["Fique parado, jantar...", "Caçar é arriscado, mas preciso de couro e carne.", "Respira fundo... foco no alvo."],
	"kotame": ["Dorme, bichão... é só um sonho.", "Se a flecha errar, estou em apuros.", "Torpor sobe devagar. Paciência."],
	"tame": ["Calma, bonitão... tenho frutinhas.", "Domar dá trabalho, mas vale a pena.", "Ele está confiando em mim, acho."],
	"pen": ["Um cercado pra ele não fugir. Faz sentido.", "Cerca por cerca, ele vai ter um lar.", "Será que ele gosta de morar aqui?"],
	"explore": ["Pra onde será que eu vou agora?", "Quero ver o que tem além daquela colina.", "Explorar é bom pra clarear a mente."],
	"seek": ["O jogador deve estar em algum lugar por aí...", "Estou indo te encontrar, sabia?", "Atravessar a ilha inteira... só pra conversar.", "Será que ele vai querer uma tribo comigo?"],
	"wait": ["Ele está bem ali! Por que não fala comigo?", "Respira, Ana... diz oi."],
	"follow": ["Estou logo atrás. Pode contar comigo.", "Atenta aos arredores, chefe."],
	"drink": ["Água fresca! Que alívio.", "Glub glub... melhor sensação do mundo."],
	"eat": ["Mastigando... nada mal.", "Comida! Bendita comida."],
	"sleep": ["Zzz... só mais cinco minutinhos."],
	"flee": ["Corre, corre, corre!!", "Eu não sou o jantar!"],
}
const T_STAGE := {
	0: ["Será que isso dá pra comer?", "Por que tudo aqui quer me morder?", "Eu bati numa árvore e não aconteceu nada... estranho.", "Preciso de ajuda... mas não vejo ninguém.", "Por que eu acordei aqui? Quem sou eu, afinal?", "Tudo isso é muito grande pra mim."],
	1: ["Madeira, pedra, fibra... é só repetir.", "Cada coisa que eu faço me deixa mais forte.", "Já aprendi o básico. O resto vem com prática."],
	2: ["Esse mundo tem regras. Se eu entender, eu domino.", "Armas e roupas fazem toda a diferença.", "Couro de bicho... eca, mas necessário."],
	3: ["Uma casa de verdade! Nunca tive nada meu.", "Com cama e fogueira, a noite deixa de ser um problema.", "Preciso aprender mais. Sinto que existe algo maior."],
	4: ["Ainda penso: quem será o jogador? Será que ele me vê?", "Se isso é um jogo, eu tenho que ser a melhor sobrevivente.", "Sou a única que sabe que estamos num jogo. Estranho e empolgante."],
}
const T_PHIL := ["Será que os dinossauros pensam também?", "Se eu cair no mar, será que o mundo acaba?", "O que tem do outro lado da ilha?", "Às vezes sinto que alguém me observa.", "Eu vou sobreviver. Eu preciso sobreviver.", "Quem projetou um lugar tão lindo e tão perigoso?", "Será que existe um final nessa história?", "Eu poderia dar nome pros bichos. Esse seria o Fofinho.", "Sozinha é difícil. Juntos seria melhor.", "Um dia ainda vou ter uma tribo enorme!"]

const G_OPEN := ["Hmm...", "Sabe de uma coisa?", "Engraçado:", "Ah, é mesmo:", "Pensando bem,", "Olha só:", "Não sei por quê, mas", "De repente percebo:", "Pera aí...", "Curioso,", "Quer saber?", "Acho que", "Dá pra acreditar?", "No fundo,", "Sinceramente,", "Agora que paro pra pensar,", "É estranho, mas", "Uma coisa me ocorreu:"]
const G_SELF := ["estou aprendendo rápido", "cada hora aqui me ensina algo", "meu corpo já se acostumou com isso", "a ilha é maior do que eu imaginava", "o silêncio daqui fala alto", "eu mudei desde que acordei", "tem algo estranho nesse mundo", "tudo parece ter regras escondidas", "meu coração acelera com qualquer sombra", "estou ficando boa nisso", "nada aqui é por acaso", "eu me sinto observada", "o mundo parece feito de blocos e de mistérios", "eu gosto mais de mim do que ontem", "ninguém me ensinou nada e mesmo assim eu sei", "cada decisão minha muda o que acontece depois"]
const G_END := [" e isso me deixa animada.", " mas ainda tenho medo.", " e eu quero ir mais longe.", " e não tenho com quem dividir.", " e talvez seja o começo de algo grande.", " e eu sorrio sem perceber.", " e mesmo assim sigo em frente.", " e a vontade de descobrir cresce.", " e isso é estranhamente reconfortante.", " e eu não sei se isso é bom ou ruim.", " e preciso lembrar disso depois.", " e o resto eu descubro caminhando."]
const G_OBS := ["O %s hoje tem um cheiro diferente.", "Percebi que o %s muda de cor conforme a hora.", "Cada vez que passo pelo %s vejo algo novo.", "Será que alguém já morou no %s antes de mim?", "Do %s dá pra ouvir bichos que eu nem conheço.", "Eu já decorei os caminhos do %s.", "Por que o %s parece tão vivo?"]
const T_HARVEST := ["Mais %s no bolso, mais perto do plano.", "Juntei %s. Esse mundo recompensa quem insiste.", "%s... quem diria que eu ia gostar disso.", "O estoque de %s está crescendo.", "Com tanto %s eu já consigo pensar no próximo passo.", "Coletar %s virou quase meditação.", "Minhas mãos já sabem pegar %s sozinhas."]
const T_WALK := ["Meus pés já conhecem esse caminho.", "Andar clareia a cabeça.", "Cada passo é um pedaço do mapa na minha cabeça.", "Será que tem algo interessante depois da curva?", "Hoje eu caminho mais firme do que ontem.", "Ouvi um barulho ali... acho que era só o vento.", "A paisagem muda a cada cem passos."]
const T_KILL := ["Não gosto disso, mas era necessário.", "Mais um passo pra sobreviver.", "Respeito o bicho. Só queria o couro e a carne.", "Minhas mãos tremem, mas eu consegui."]
const T_FEED := ["Ele está confiando mais em mim.", "Dorme tranquilo, eu cuido de você.", "Cada fruta é um pedacinho de confiança.", "Quase lá... falta pouco pra ele ser meu amigo."]

func _gen_thought(b: Dictionary) -> String:
	var bm := str(WorldGen.Biome.keys()[w.gen.biome_at(b.pos.x, b.pos.z)]).to_lower()
	var names := {"beach": "litoral", "forest": "bosque", "meadow": "campo", "redwood": "bosque de sequoias", "swamp": "pântano", "snow": "gelo", "rock": "pedregal", "volcanic": "terreno vulcânico", "plateau": "planalto", "sea": "mar"}
	var place: String = names.get(bm, "lugar")
	var r := _rng.randi() % 3
	if r == 0:
		return str(G_OBS[_rng.randi() % G_OBS.size()]) % place
	return "%s %s%s" % [G_OPEN[_rng.randi() % G_OPEN.size()], G_SELF[_rng.randi() % G_SELF.size()], G_END[_rng.randi() % G_END.size()]]

func _pick_new(b: Dictionary, pool: Array) -> String:
	var rec: Array = b.recent
	var cand: Array = []
	for t in pool:
		if not rec.has(t):
			cand.append(t)
	if cand.is_empty():
		cand = pool
	var pick: String = str(cand[_rng.randi() % cand.size()])
	rec.append(pick)
	while rec.size() > 40:
		rec.pop_front()
	return pick

func _flavor_thought(b: Dictionary) -> void:
	var pool: Array = []
	var kn := int(b.know)
	if float(b.food) < 40.0:
		pool.append_array(T_HUNGRY)
	if float(b.water) < 40.0:
		pool.append_array(T_THIRST)
	if float(b.hp) < float(b.hpmax) * 0.55:
		pool.append_array(T_HURT)
	var tod := fposmod(w.tod, 24.0)
	if tod >= 5.0 and tod < 8.5:
		pool.append_array(T_DAWN)
	elif tod >= 8.5 and tod < 17.5:
		pool.append_array(T_DAY)
	elif tod >= 17.5 and tod < 20.5:
		pool.append_array(T_DUSK)
	else:
		pool.append_array(T_NIGHT)
	if int(w.weather) != 0:
		pool.append_array(T_RAIN)
	var bm: String = str(WorldGen.Biome.keys()[w.gen.biome_at(b.pos.x, b.pos.z)])
	if T_BIOME.has(bm):
		pool.append_array(T_BIOME[bm])
	var g := str(b.goal)
	if T_GOAL.has(g):
		for tx in T_GOAL[g]:
			var line: String = str(tx)
			if line.contains("%s"):
				line = line % str(b.want if str(b.want) != "" else "materiais")
			pool.append(line)
			pool.append(line)
	pool.append_array(T_STAGE.get(mini(kn, 4), []))
	pool.append_array(T_STAGE.get(mini(kn, 4), []))
	pool.append_array(T_PHIL)
	if (b.inv as Inventory).count("madeira") >= 40:
		pool.append("Tanta madeira... minhas costas reclamam.")
	if bool(b.has_axe) and kn >= 1:
		pool.append("Meu machado é meu melhor amigo.")
	if (b.pets as Array).size() > 0 or bool(b.pen_done):
		pool.append("Meu dino domado é o meu orgulho.")
		pool.append("Será que ele sente minha falta?")
	if bool(b.bdone):
		pool.append("Casa pronta. Só falta alguém pra dividir.")
	if _rng.randf() < 0.45:
		for tries in 4:
			var gt := _gen_thought(b)
			if not (b.recent as Array).has(gt):
				(b.recent as Array).append(gt)
				_thought(b, gt)
				return
	# evita repetir os últimos pensamentos
	var rec: Array = b.recent
	var cand: Array = []
	for t in pool:
		if not rec.has(t):
			cand.append(t)
	if cand.is_empty():
		cand = pool
	var pick: String = str(cand[_rng.randi() % cand.size()])
	rec.append(pick)
	while rec.size() > 40:
		rec.pop_front()
	_thought(b, pick)

func _seeker_story(b: Dictionary, dt: float) -> void:
	b.age = float(b.age) + dt
	var ag := float(b.age)
	if _once(b, "birth"):
		_thought(b, "Onde eu estou?! Que lugar é esse? Acabei de... existir?")
		_thought(b, "Tudo é quadradinho e tem uns bichos enormes lá longe. Isso é o mundo pré-histórico?!")
		_thought(b, "Calma, Lúcia. Respira. Eu não sei nada ainda, mas posso aprender.")
	if ag > 18.0 and _once(b, "needs0"):
		_thought(b, "Estou com sede e fome. Meu corpo pede coisas, mas eu não sei o que fazer.")
	for r in RESEARCH:
		if ag >= float(r[0]) and int(b.know) < int(r[1]):
			_search(b, str(r[2]), str(r[3]))
			_thought(b, str(r[4]))
			b.know = int(r[1])
			b.think_t = 0.0
			if int(r[1]) == 4:
				w.toast.emit("%s descobriu que está num jogo!" % str(b.name), "info")
	for er in EXTRA_RESEARCH:
		if ag >= float(er[0]) and _once(b, "xr_%d" % int(er[0])):
			_search(b, str(er[1]), str(er[2]))
	b.story_t = float(b.story_t) + dt
	if float(b.story_t) > (9.0 if int(b.know) < 1 else 17.0):
		b.story_t = _rng.randf() * 5.0
		_flavor_thought(b)
	# reações a eventos
	if int(ag) % 2 == 0 and int(ag * 10.0) % 10 < 2:
		for rid in w.recs:
			var rr: Dictionary = w.recs[rid]
			if Vector2(rr.pos.x - b.pos.x, rr.pos.z - b.pos.z).length() < 38.0:
				var sp: Dictionary = Data.species[rr.sid]
				if _once(b, "sp_" + str(rr.sid)):
					var nm := str(sp.name)
					var how := "Parece manso. Quem sabe eu consiga domar." if bool(sp.passive) else ("Parece perigoso! Melhor manter distância." if float(sp.dmg) > 0.0 and float(sp.power) >= 2.0 else "Cuidado com esse.")
					if bool(sp.flying):
						how = "Voa! Que inveja."
					elif float(sp.length) > 10.0:
						how = "É ENORME! Meu coração parou."
					_thought(b, "Um %s! %s" % [nm, how])
					if _once(b, "sr_pred") and float(sp.dmg) > 0.0 and not bool(sp.passive):
						_search(b, "o que é um %s" % nm, "Predador de nível de perigo %d. Evite chegar perto sem armadura e arma." % int(sp.power))
				break
		if _once(b, "night") and (w.tod > 20.5 or w.tod < 5.0):
			_thought(b, "Escureceu... à noite deve ser ainda mais perigoso.")
			_search(b, "como sobreviver à noite", "Fogueira, abrigo e ficar longe de predadores.")
		elif not b.flags.has("night"):
			pass
		if float(b.hp) < float(b.hpmax) * 0.6 and _once(b, "hurt"):
			_thought(b, "Ai! Isso doeu. Preciso me proteger melhor.")
			_search(b, "como curar ferimentos", "Comer e descansar recuperam a vida aos poucos.")
		if _pd(b) < 45.0 and _once(b, "player_near"):
			_thought(b, "Tem alguém ali... será que é o jogador?")
		if int(w.weather) != 0 and _once(b, "rain1"):
			_thought(b, "O céu está chorando! Chuva de verdade!")

## Mundos salvos em versões antigas não têm a Lúcia/Caio: cria/renomeia/reinicia a história deles.
func _ensure_story_bots() -> void:
	var names := {0: "Lúcia", 1: "Caio"}
	for idx in [0, 1]:
		var found := {}
		for b in bots:
			if int(b.id) == idx:
				found = b
		if found.is_empty():
			var p := Vector3(w.spawn_pos.x + _rng.randf_range(-300.0, 300.0), 0.0, w.spawn_pos.z - _rng.randf_range(150.0, 450.0))
			p = Vector3(clampf(p.x, 20.0, WorldGen.WORLD - 20.0), 0.0, clampf(p.z, 20.0, WorldGen.WORLD - 20.0))
			for k in 30:
				if w.gen.height_at(p.x, p.z) > 1.0:
					break
				p = Vector3(_rng.randf_range(100.0, 900.0), 0.0, _rng.randf_range(100.0, 800.0))
			p.y = w.gen.height_at(p.x, p.z)
			found = _new_bot(p)
			found.id = idx
			_next_id -= 1
			_next_id = maxi(_next_id, bots.size() + 1)
			bots.append(found)
		found.name = names[idx]
		if idx == 1:
			# Caio NÃO vem procurar o jogador (e o chat não mostra pensamento dele): ele vive a vida dele,
			# é o mais inteligente do mundo (casas grandes, doma sem trapaça) e só encontra o jogador por acaso.
			found.seeker = false
			found.genius = true
			continue
		if not bool(found.seeker):
			found.seeker = true
			found.age = 0.0
			found.know = 0
			found.flags = {}
			found.phase = 0
			found.pen = Vector3(-1, -1, -1)
			found.pen_n = 0
			found.pen_done = false
			found.mission = ""
			found.born = false
			found.recent = []
			found.joined = false
			found.hurry = false
		elif int(found.get("know", 0)) == 0 and float(found.get("age", 0.0)) <= 0.0:
			found.born = false

func _seeker_bot() -> Dictionary:
	for b in bots:
		if int(b.id) == 0:
			return b
	return {}

## Você fala com a Lúcia de qualquer distância (chat). Ela entende pedidos como "vem aqui logo".
func remote_message(text: String) -> String:
	if text.strip_edges() == "":
		return ""
	var b := _seeker_bot()
	_entry("V", text)
	var s0 := _norm(text)
	for o in bots:
		if o != b and bool(o.joined) and _has(s0, [_norm(str(o.name))]):
			var rr := _remote_cmd(o, s0)
			if rr == "":
				rr = _chat_reply(o, s0)
			rr = "%s: %s" % [str(o.name), rr]
			_entry("L", rr)
			return rr
	if b.is_empty():
		_entry("L", "(A Lúcia ainda não existe neste mundo.)")
		return ""

	var s := _norm(text)
	var d := int(_pd(b))
	var reply := ""
	b.trust = mini(100, int(b.trust) + 3)
	if _has(s, ["vem aqui", "venha", "vem logo", "vem me", "me encontra", "apressa", "rapido", "corre", "anda logo", "depressa", "vem pra ca"]):
		b.hurry = true
		if bool(b.joined):
			b.mission = "come"
			b.goal = "seek"
			reply = "Já estou indo, chefe! Cheguei aí rapidinho."
		elif int(b.phase) in [PH_SEEK, PH_WAIT]:
			reply = "Já estou chegando! Faltam uns %d metros." % d
		elif _has_flyer(b):
			reply = "Tenho meu voador! Estou indo agora mesmo!"
			b.phase = PH_SEEK
		else:
			reply = "Tá bom, tá bom! Vou me apressar: preciso de um dinossauro voador pra chegar aí rápido!"
			if int(b.know) < 4:
				b.age = maxf(float(b.age), 330.0)
			if int(b.phase) == PH_PEN or int(b.phase) == PH_PREP and (b.pets as Array).size() > 0:
				b.phase = PH_FLY
		_thought(b, "O jogador me chamou! Preciso me apressar!")
	elif _has(s, ["calma", "sem pressa", "devagar", "pode esperar"]):
		b.hurry = false
		reply = "Beleza, sem pressa. Faço no meu ritmo."
	elif _has(s, ["fazendo", "faz ", "como esta", "status", "onde voce", "novidade"]):
		reply = "Estou %s. Fico a uns %d m de você." % [str(b.label).to_lower(), d]
	elif _has(s, ["quem e voce", "seu nome", "quem eh"]):
		reply = "Sou a Lúcia! Acordei aqui sem saber de nada e fui descobrindo tudo sozinha."
	elif _has(s, ["jogo", "ark", "jogador"]):
		reply = "Pois é! Descobri que estamos num jogo inspirado em ARK. Você é o jogador, né?" if int(b.know) >= 4 else "Jogo? Eu nem sei direito onde estou ainda..."
	elif _has(s, ["onde voce", "cade voce", "aonde"]):
		var pp := w.player.global_position
		var dx := float(b.pos.x) - pp.x
		var dz := float(b.pos.z) - pp.z
		var dirs := ("sul" if dz > 0 else "norte") if absf(dz) > absf(dx) else ("leste" if dx > 0 else "oeste")
		reply = "Estou a uns %d metros de você, para o %s." % [d, dirs]
	elif _has(s, ["pensando", "pensa em"]):
		reply = "Agora? %s" % _pickr(b, T_PHIL)
	else:
		reply = _remote_cmd(b, s)
		if reply == "":
			reply = _chat_reply(b, s)
	_entry("L", reply)
	if w.player != null and _pd(b) < 70.0:
		w.npc_speech.emit(int(b.id), str(b.name), reply)
	return reply

## Comandos de longe (pelo chat): espera, segue, doma, constrói casa/mansão, pega/junta recurso. "" = não era um comando.
const ORDER_ITEMS := {"madeira": ["madeira", "tronco", "lenha"], "pedra": ["pedra", "rocha"], "fibra": ["fibra", "mato"], "fruta": ["fruta", "baga", "comida"], "silex": ["silex"]}

func _remote_cmd(b: Dictionary, s: String) -> String:
	var joined := bool(b.joined)
	if _has(s, ["constru", "faz uma casa", "faca uma casa", "mansao", "nova casa"]) and _has(s, ["casa", "mansao", "base", "abrigo"]):
		if not joined and not bool(b.seeker):
			return "Só construo pra quem é da minha tribo."
		if not joined:
			return "Anotado! Primeiro preciso terminar de me preparar, mas casa eu faço sim."
		b.base = Vector3(-1, -1, -1)
		b.bdone = false
		b.bpl = []
		b.bidx = 0
		b.mission = ""
		b.cmd = "work"
		b.goal = "idle"
		b.think_t = 0.0
		b.want_mansion = _has(s, ["mansao", "grande", "luxo"])
		_thought(b, "Vou construir %s. Ordem do chefe!" % ("uma MANSÃO" if bool(b.want_mansion) else "uma casa nova"))
		return "Pode deixar! Vou escolher um terreno e construir %s." % ("uma mansão" if bool(b.want_mansion) else "uma casa")
	if _has(s, ["demol", "destroi", "derruba", "desfaz"]) and _has(s, ["casa", "base", "mansao", "abrigo"]):
		if not joined:
			return "Só demolho a minha casa se a gente for da mesma tribo."
		if (b.base as Vector3).x < 0.0:
			return "Ainda não tenho casa para demolir."
		_abandon_base(b)
		return "Pronto, demoli a casa velha. Quer que eu faça uma nova?"
	if _has(s, ["pega", "pegue", "junta", "colet", "traz", "corta", "busca"]):
		for it in ORDER_ITEMS:
			if _has(s, ORDER_ITEMS[it]):
				if not joined:
					return "Ainda não somos da mesma tribo... mas se você me convidar, eu trago %s." % str(Data.items[it].name).to_lower()
				b.order_item = it
				b.order_n = (b.inv as Inventory).count(it) + 20
				b.mission = ""
				b.cmd = "work"
				b.think_t = 0.0
				_thought(b, "Missão: juntar %s para o chefe." % str(Data.items[it].name).to_lower())
				return "Beleza! Vou juntar uns 20 de %s e guardo comigo." % str(Data.items[it].name).to_lower()
	if _has(s, ["dom"]) and joined:
		return _cmd_tame(b, s)
	if _has(s, ["espera", "fique", "fica ", "aguarda", "para ai", "parado"]) and not _has(s, ["vem", "venha"]):
		if joined:
			return _cmd_stay(b)
		b.hurry = false
		return "Combinado, vou esperar o momento certo."
	if _has(s, ["segue", "siga", "me acompanha"]):
		if joined:
			b.mission = "come"
			b.goal = "seek"
			b.cmd = "follow"
			return "Já estou indo até você e depois sigo de perto!"
		b.hurry = true
		return "Quero chegar até você, mas ainda estou me preparando."
	return ""

func seeker_info() -> Dictionary:
	for b in bots:
		if _vis(b):
			return {"name": str(b.name), "goal": str(b.label), "level": int(b.level), "phase": int(b.phase), "joined": bool(b.joined), "dist": _pd(b), "hp": float(b.hp), "know": int(b.know)}
	return {}

func pos_of(id: int) -> Vector3:
	for b in bots:
		if int(b.id) == id:
			return b.pos
	return Vector3.ZERO

func presim(minutes: float) -> void:
	var dt := 2.5
	var steps := int(minutes * 60.0 / dt)
	var sim_tod := 8.0
	for s in steps:
		sim_tod = fposmod(sim_tod + dt * 24.0 / World.DAY_SECONDS, 24.0)
		for b in bots:
			if not bool(b.seeker):
				_step(b, dt, sim_tod, true)
		if s % 4 == 0:
			_social(true)
		if s % 20 == 0:
			w.loading.emit(0.72 + 0.24 * float(s) / float(steps), "Os sobreviventes estão vivendo na ilha...")
			await w.get_tree().process_frame

# ------------------------------------------------------------------ laço
func tick(dt: float) -> void:
	var pp := w.player.global_position
	var actors := 0
	for b in bots:
		var d := Vector2(b.pos.x - pp.x, b.pos.z - pp.z).length()
		var near := d < 105.0 and float(b.respawn_in) < 0.0
		if bool(b.seeker) and not bool(b.born):
			b.born = true
		if bool(b.seeker) and not bool(b.joined) and float(b.respawn_in) < 0.0:
			_seeker_story(b, dt * (2.5 if bool(b.hurry) else (1.9 if str(b.name) == "Caio" else 1.0)))
		b.acc += dt
		var step := 0.0 if near else 1.2
		if b.acc >= step:
			_step(b, b.acc, w.tod, false)
			b.acc = 0.0
		_watchdog(b, dt)
		if near and b.actor == null and actors < 5:
			_make_actor(b)
		elif (not near or d > 125.0) and b.actor != null:
			(b.actor as Node3D).queue_free()
			b.actor = null
		if b.actor != null:
			actors += 1
			_update_actor(b, dt)
	_soc_t += dt
	if _soc_t > 2.0:
		_soc_t = 0.0
		_social(false)

## Vigia anti-travamento: se o bot fica mais de 45 s no mesmo lugar tentando ir/coletar/beber, desiste desse alvo e tenta outro caminho.
func _watchdog(b: Dictionary, dt: float) -> void:
	if float(b.respawn_in) >= 0.0 or bool(b.sleeping):
		return
	if not (str(b.goal) in ["gather", "drink", "eat", "explore", "hunt", "seek", "deliver", "flee"]):
		b["wd_t"] = 0.0
		b["wd_pos"] = b.pos
		return
	var wp: Vector3 = b.get("wd_pos", b.pos)
	if (b.pos as Vector3).distance_to(wp) > 1.5:
		b["wd_pos"] = b.pos
		b["wd_t"] = 0.0
		return
	b["wd_t"] = float(b.get("wd_t", 0.0)) + dt
	if float(b["wd_t"]) < 45.0:
		return
	b["wd_t"] = 0.0
	b["wd_pos"] = b.pos
	if int(b.tres) >= 0:
		var bad: Array = b.get("bad", [])
		bad.append(int(b.tres))
		if bad.size() > 40:
			bad.pop_front()
		b["bad"] = bad
	b.tres = -1
	b.goal = "idle"
	var a := _rng.randf() * TAU
	b.tpos = Vector3(clampf(float(b.pos.x) + cos(a) * 40.0, 8.0, WorldGen.WORLD - 8.0), 0.0, clampf(float(b.pos.z) + sin(a) * 40.0, 8.0, WorldGen.WORLD - 8.0))
	b.detour = 6.0

func _step(b: Dictionary, dt: float, tod: float, sim: bool) -> void:
	if float(b.respawn_in) >= 0.0:
		b.respawn_in = float(b.respawn_in) - dt
		if float(b.respawn_in) < 0.0:
			_respawn(b)
		return
	var inv: Inventory = b.inv
	b.food = maxf(0.0, float(b.food) - 0.085 * dt * (1.3 if float(b.speed) > 5.0 else 1.0))
	b.water = maxf(0.0, float(b.water) - 0.13 * dt)
	if float(b.food) <= 0.0 or float(b.water) <= 0.0:
		b.hp = float(b.hp) - 0.9 * dt
	elif float(b.hp) < float(b.hpmax):
		b.hp = minf(float(b.hpmax), float(b.hp) + (2.0 if b.sleeping else 0.5) * dt)
	if float(b.hp) <= 0.0:
		_die(b, sim)
		return
	var k := (3.0 if bool(b.hurry) else (2.2 if str(b.name) == "Caio" else 1.6)) if bool(b.seeker) and not bool(b.joined) else 1.0
	b.act_t = maxf(0.0, float(b.act_t) - dt * k)
	b.fx_t = maxf(0.0, float(b.fx_t) - dt)
	b.say_t = maxf(0.0, float(b.say_t) - dt)
	b.talk_t = maxf(0.0, float(b.talk_t) - dt)
	if not sim and float(b.say_t) <= 0.0 and _rng.randf() < dt / 55.0 and _pd(b) < 22.0:
		_ambient(b)
	b.think_t = float(b.think_t) - dt
	if float(b.think_t) <= 0.0:
		b.think_t = 1.0 + _rng.randf() * 0.8
		_think(b, tod)
	_act(b, dt * k, tod)
	if _vis(b) and not sim:
		if str(b.label) != str(b.last_label):
			b.last_label = str(b.label)
			_log(b, str(b.label))
		if float(b.walked) >= 35.0:
			var bmn := str(WorldGen.Biome.keys()[w.gen.biome_at(b.pos.x, b.pos.z)]).to_lower()
			_log(b, "Andou %d m (região: %s)" % [int(b.walked), bmn])
			if _rng.randf() < 0.35:
				_thought(b, _pick_new(b, T_WALK))
			b.walked = 0.0
	for pid in b.pets.duplicate():
		var r: Dictionary = w.recs.get(int(pid), {})
		if r.is_empty():
			b.pets.erase(pid)
		elif r.node == null and Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length() > 9.0:
			var a := _rng.randf() * TAU
			r.pos = Vector3(b.pos.x + cos(a) * 3.5, b.pos.y, b.pos.z + sin(a) * 3.5)
			r.pos.y = w.gen.height_at(r.pos.x, r.pos.z)

# ------------------------------------------------------------------ decisão
func _power(b: Dictionary) -> float:
	var p := 1.0 + float(b.level) / 6.0 + (1.0 if b.weapon != "" else 0.0) + float(b.pets.size()) * 1.2
	for s in b.armor:
		p += float(b.armor[s]) * 0.3
	return p

func _armor_def(b: Dictionary) -> float:
	var d := 0.0
	for s in b.armor:
		d += float(b.armor[s]) * 0.05
	return minf(0.6, d)

func _danger(b: Dictionary) -> Vector3:
	var pw := _power(b)
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		if bool(r.tamed):
			continue
		var d := Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length()
		if d > 30.0:
			continue
		var sp: Dictionary = Data.species[r.sid]
		var hostile: bool = str(sp.temper) in ["aggressive", "extreme", "night", "territorial", "hot"] and float(sp.dmg) > 0.0
		if hostile and float(sp.power) + 0.3 > pw * 0.85 and d < 28.0:
			if _vis(b) and _once(b, "fled_" + str(r.sid)):
				_log(b, "Fugiu de um %s agressivo" % str(sp.name))
				_thought(b, "Um %s agressivo! Eu não vou enfrentar isso. Corre!" % str(sp.name))
			return r.pos
	return Vector3(-999, 0, -999)

func _think(b: Dictionary, tod: float) -> void:
	if float(b.talk_t) > 0.0:
		b.goal = "talk"
		return
	if b.goal == "talk":
		b.goal = "idle"
	if b.goal == "flee" and float(b.flee_t) > 0.0:
		return
	var dg := _danger(b)
	if dg.x > -900.0:
		var away := Vector3(b.pos.x - dg.x, 0, b.pos.z - dg.z)
		away = away.normalized() if away.length() > 0.1 else Vector3(1, 0, 0)
		b.goal = "flee"
		b.flee_t = 7.0
		b.tpos = b.pos + away * 70.0
		b.label = "Fugindo!"
		return
	if float(b.hp) < float(b.hpmax) * 0.5 and (b.inv as Inventory).count("bandagem") > 0:
		(b.inv as Inventory).remove("bandagem", 1)
		b.hp = minf(float(b.hpmax), float(b.hp) + 40.0)
		_log(b, "Usou uma bandagem")
		b.fx = "eat"
		b.fx_t = 0.45
	if float(b.hp) < float(b.hpmax) * 0.4 and b.goal != "rest" and float(b.water) >= 25.0 and float(b.food) >= 25.0:
		b.goal = "rest"
		b.label = "Descansando"
		return
	if b.goal == "rest" and float(b.hp) < float(b.hpmax) * 0.8 and float(b.water) >= 25.0 and float(b.food) >= 25.0:
		return   # descansa só se não estiver com fome/sede (antes ficava parado até morrer de sede: não regenera sem comida/água)
	if float(b.water) < 45.0:
		_goto_water(b)
		return
	if float(b.food) < 45.0:
		if _has_food(b):
			b.goal = "eat"
			b.label = "Comendo"
		else:
			_find_food(b)
		return
	if bool(b.joined):
		_think_joined(b)
		return
	if str(b.goal) in ["seek", "wait", "deliver", "kotame", "pen"]:
		return
	var night := tod > 20.5 or tod < 5.0
	if night and b.bdone and b.base.x >= 0.0 and str(b.mission) == "" and int(b.phase) < PH_SEEK:
		b.goal = "sleep"
		b.tpos = _base_center(b)
		b.label = "Dormindo"
		return
	if b.goal in ["drink", "eat", "rest", "flee", "sleep"]:
		b.goal = "idle"
	if b.goal in ["gather", "build", "hunt", "tame", "explore"] and float(b.act_t) >= 0.0 and b.goal != "idle":
		# mantém a meta se ainda faz sentido; replaneja de vez em quando
		if _rng.randf() > 0.35:
			return
	_plan(b)

func _has_food(b: Dictionary) -> bool:
	var inv: Inventory = b.inv
	return inv.count("carne_assada") + inv.count("carne_crua") + inv.count("fruta_assada") + inv.count("fruta") > 0

func _goto_water(b: Dictionary) -> void:
	var best := Vector3(-1, -1, -1)
	var bd := 1e9
	for p in water_spots:
		var d := Vector2(p.x - b.pos.x, p.z - b.pos.z).length()
		if d < bd:
			bd = d
			best = p
	if best.x < 0.0:
		return
	b.goal = "drink"
	b.tpos = best
	b.label = "Andando até a água (%d m)" % int(bd)

func _find_food(b: Dictionary) -> void:
	if b.weapon != "" and _pick_prey(b, false) >= 0:
		_start_hunt(b)
	else:
		_gather(b, "fruta")

func _can_craft(b: Dictionary, rid: String) -> bool:
	var r := Data.recipe(rid)
	return not r.is_empty() and (b.inv as Inventory).has_all(r["in"])

func _craft(b: Dictionary, rid: String) -> bool:
	var r := Data.recipe(rid)
	if r.is_empty() or not (b.inv as Inventory).has_all(r["in"]):
		return false
	(b.inv as Inventory).take_all(r["in"])
	for k in r.out:
		(b.inv as Inventory).add(k, int(r.out[k]))
	b.act_t = 1.6
	b.fx = "build"
	b.fx_t = 0.45
	b.label = "Fabricando %s" % Data.items[r.out.keys()[0]].name
	_log(b, "Fabricou %s" % Data.items[r.out.keys()[0]].name)
	var tl := {"machado_pedra": "Um machado! Agora consigo cortar árvores direito.", "picareta_pedra": "Picareta pronta. As rochas não vão me parar.", "lanca": "Uma lança! Já me sinto mais segura.", "arco": "Fiz um ARCO! Igual no ARK. Agora preciso de flechas.", "flecha_narc": "Flechas narcóticas: derrubam o bicho sem matar. Genial.", "peito_fibra": "Minha primeira roupa! Meio áspera, mas é minha.", "peito_couro": "Armadura de couro! Agora sim pareço uma sobrevivente."}
	if _vis(b) and tl.has(rid) and _once(b, "c_" + rid):
		_thought(b, str(tl[rid]))
	_xp(b, 10)
	match rid:
		"machado_pedra": b.has_axe = true
		"picareta_pedra": b.has_pick = true
		"lanca": b.weapon = "lanca"
		"clava": if b.weapon == "": b.weapon = "clava"
	if rid.ends_with("_fibra") or rid.ends_with("_couro"):
		var tier := 1 if rid.ends_with("_fibra") else 2
		var slot: String = Data.items[r.out.keys()[0]].armor.slot
		b.armor[slot] = maxi(int(b.armor[slot]), tier)
		(b.inv as Inventory).remove(r.out.keys()[0], 1)
	return true

func _xp(b: Dictionary, n: int) -> void:
	b.xp = int(b.xp) + n
	while int(b.xp) >= Data.xp_needed(int(b.level)) and int(b.level) < 60:
		b.xp = int(b.xp) - Data.xp_needed(int(b.level))
		b.level = int(b.level) + 1
		var order := ["hp", "melee", "speed", "hp", "weight", "melee"]
		if str(b.name) == "Caio":
			order = ["melee", "hp", "melee", "weight", "hp", "speed"]  # guerreiro: dano e vida
		elif bool(b.seeker):
			order = ["speed", "hp", "weight", "hp", "melee", "speed"]  # exploradora: velocidade e carga
		var pick: String = order[int(b.level) % order.size()]
		b.attr[pick] = int(b.attr[pick]) + 1
		b.hpmax = 100.0 + 8.0 * float(int(b.level) - 1) + 8.0 * float(b.attr.hp)
		var nm := {"hp": "Vida", "melee": "Dano corpo a corpo", "speed": "Velocidade", "weight": "Peso"}
		_log(b, "Subiu para o nível %d e gastou o ponto de atributo em %s" % [int(b.level), nm[pick]])

func _need(b: Dictionary, cost: Dictionary) -> bool:
	## true se já tem tudo; senão define a meta de coletar o que falta
	var inv: Inventory = b.inv
	for k in cost:
		if inv.count(k) < int(cost[k]):
			_gather(b, k)
			return false
	return true

func _plan(b: Dictionary) -> void:
	var inv: Inventory = b.inv
	if str(b.mission) != "":
		_mission(b)
		return
	if bool(b.bdone) and w.play_time - float(b.get("clean_t", 0.0)) > 120.0:
		b.clean_t = w.play_time
		_cleanup_strays(b)
	if str(b.get("order_item", "")) != "":
		var oi: String = str(b.order_item)
		if inv.count(oi) < int(b.order_n):
			_gather(b, oi)
			return
		b.order_item = ""
		_log(b, "Terminou a missão de juntar %s" % str(Data.items[oi].name))
	var kn := int(b.know) if bool(b.seeker) and not bool(b.joined) else 99
	if kn < 1:
		_explore(b)
		return
	if not b.has_axe:
		if _need(b, {"madeira": 3, "pedra": 3, "fibra": 2}):
			_craft(b, "machado_pedra")
		return
	if not b.has_pick:
		if _need(b, {"madeira": 3, "pedra": 4, "fibra": 2}):
			_craft(b, "picareta_pedra")
		return
	if kn < 2:
		if inv.count("madeira") < 15:
			_gather(b, "madeira")
		else:
			_explore(b)
		return
	if b.weapon == "":
		if _need(b, {"madeira": 4, "pedra": 2, "fibra": 4}):
			_craft(b, "lanca")
		return
	for p in ["peito", "calca", "cap", "bota"]:
		var slot: String = {"peito": "chest", "calca": "legs", "cap": "head", "bota": "feet"}[p]
		if int(b.armor[slot]) < 1:
			if _need(b, Data.recipe("%s_fibra" % p)["in"]):
				_craft(b, "%s_fibra" % p)
			return
	if kn < 3:
		_explore(b)
		return
	if b.base.x < 0.0:
		_choose_base(b)
		return
	if not b.bdone:
		_build_step(b)
		return
	if bool(b.seeker) and int(b.phase) < PH_DONE and kn < 4:
		_explore(b)
		return
	if bool(b.seeker) and int(b.phase) < PH_DONE:
		if int(b.phase) == 0:
			b.phase = PH_PREP
			_log(b, "Casa pronta. Agora vai fazer arco e flechas narcóticas para domar um dino.")
		_seeker(b)
		return
	if b.bdone and kn >= 3 and _should_relocate(b):
		_abandon_base(b)
		return
	if kn >= 3:
		for wsh in [["tocha", 1], ["corda", 4], ["bandagem", 4], ["flecha", 16]]:
			var wid: String = wsh[0]
			if inv.count(wid) < int(wsh[1]):
				var wr := Data.recipe(wid)
				if not wr.is_empty():
					if _need(b, wr["in"]):
						_craft(b, wid)
					return
		if inv.count("carne_assada") >= 3 and _craft(b, "carne_seca"):
			return
	if inv.count("carne_crua") >= 2 and b.bdone and kn >= 3:
		if Vector2(b.pos.x - b.base.x, b.pos.z - b.base.z).length() > 7.0:
			b.goal = "explore"
			b.tpos = _base_center(b)
			b.label = "Voltando para casa para cozinhar"
			return
		if _craft(b, "carne_assada"):
			return
	if b.bdone and kn >= 3 and _cook_step(b):
		return
	if inv.count("couro") < 36 and _pick_prey(b, true) >= 0:
		_start_hunt(b)
		return
	if b.pets.size() < 2 and _pick_tame(b) >= 0:
		_start_tame(b)
		return
	for p in ["peito", "calca", "cap", "bota"]:
		var slot2: String = {"peito": "chest", "calca": "legs", "cap": "head", "bota": "feet"}[p]
		if int(b.armor[slot2]) < 2 and inv.count("couro") >= int(Data.recipe("%s_couro" % p)["in"]["couro"]) and inv.count("fibra") >= int(Data.recipe("%s_couro" % p)["in"]["fibra"]):
			_craft(b, "%s_couro" % p)
			return
	if inv.count("madeira") < 40:
		_gather(b, "madeira")
	elif _rng.randf() < 0.5 and b.weapon != "" and _pick_prey(b, true) >= 0:
		_start_hunt(b)
	else:
		_explore(b)

func _explore(b: Dictionary) -> void:
	var tr: Dictionary = tribes.get(int(b.tribe), {})
	var around: Vector3 = b.pos
	if not tr.is_empty() and tr.base.x >= 0.0 and _rng.randf() < 0.6:
		around = tr.base
	for k in 12:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(40.0, 160.0)
		var p := around + Vector3(cos(a) * d, 0, sin(a) * d)
		p.x = clampf(p.x, 8.0, WorldGen.WORLD - 8.0)
		p.z = clampf(p.z, 8.0, WorldGen.WORLD - 8.0)
		if w.gen.height_at(p.x, p.z) > 0.5:
			b.goal = "explore"
			b.tpos = p
			b.label = "Explorando: andando %d m" % int(Vector2(p.x - b.pos.x, p.z - b.pos.z).length())
			return

# ------------------------------------------------------------------ coleta
func _gather(b: Dictionary, item: String) -> void:
	var types: Array = {"madeira": [0], "pedra": [1], "fibra": [3, 2], "fruta": [2], "narcobaga": [2], "silex": [1]}.get(item, [0])
	var best := -1
	var bd := 1e9
	for rr in [70.0, 140.0, 240.0]:
		for i in w.field.query_near(b.pos, rr):
			if types.has(int(w.field.rtype[i])) and not (b.get("bad", []) as Array).has(i):
				var d: float = w.field.rpos[i].distance_to(b.pos)
				if d < bd:
					bd = d
					best = i
		if best >= 0:
			break
	if best < 0:
		_explore(b)
		return
	b.goal = "gather"
	b.want = item
	b.tres = best
	b.tpos = w.field.rpos[best]
	b.label = "Andando até %s para coletar %s (%d m)" % [["uma árvore", "uma rocha", "um arbusto", "um mato"][int(w.field.rtype[best])] , Data.items[item].name, int(bd)]

func _harvest(b: Dictionary, rid: int) -> void:
	var f := w.field
	if f.alive[rid] == 0:
		b.goal = "idle"
		b.tres = -1
		return
	var nt: String = Data.NODE_KEYS[f.rtype[rid]]
	var nd: Dictionary = Data.nodes[nt]
	var tool: bool = (nd.tool == "axe" and b.has_axe) or (nd.tool == "pick" and b.has_pick)
	var units := mini((3 if tool else 1) * int(nd.per_hit), f.amount[rid])
	(b.inv as Inventory).add(nd.item, units)
	for k in nd.extra:
		if _rng.randf() < float(nd.extra[k]) * (1.8 if tool else 1.0):
			(b.inv as Inventory).add(k, 1)
	f.amount[rid] -= units
	b.fx = "hit" if nt != "bush" and nt != "reed" else "gather"
	b.fx_t = 0.45
	_xp(b, units)
	if _vis(b) and _once(b, "h_" + str(nd.item)):
		_thought(b, "Consegui %s! Já pesquisei: serve pra muita coisa." % str(Data.items[nd.item].name).to_lower())
	if _vis(b):
		_hv_acc[nd.item] = int(_hv_acc.get(nd.item, 0)) + units
		if int(_hv_acc[nd.item]) >= 6:
			_log(b, "Coletou %d %s" % [int(_hv_acc[nd.item]), Data.items[nd.item].name])
			_thought(b, _pick_new(b, T_HARVEST.map(func(t): return str(t) % str(Data.items[nd.item].name).to_lower())))
			_hv_acc[nd.item] = 0
	if f.amount[rid] <= 0:
		f.set_alive(rid, false)
		f.regrow_at[rid] = w.play_time + float(nd.regrow)
		b.tres = -1
		b.goal = "idle"
	# já tem o bastante? replaneja
	if b.want != "" and (b.inv as Inventory).count(b.want) >= 24:
		b.goal = "idle"

# ------------------------------------------------------------------ casa
func _choose_base(b: Dictionary) -> void:
	var tr: Dictionary = tribes.get(int(b.tribe), {})
	var around: Vector3 = b.pos
	var near_tribe := false
	if not tr.is_empty() and tr.base.x >= 0.0:
		around = tr.base
		near_tribe = true
	var best := Vector3(-1, -1, -1)
	var bs := -1e9
	for k in 50:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(14.0, 26.0) if near_tribe else _rng.randf_range(10.0, 110.0)
		var p := around + Vector3(cos(a) * d, 0, sin(a) * d)
		var h := w.gen.height_at(p.x, p.z)
		if h < 1.8 or h > 18.0 or w.gen.slope_at(p.x, p.z) > 0.25:
			continue
		if not (w.gen.biome_at(p.x, p.z) in [WorldGen.Biome.FOREST, WorldGen.Biome.MEADOW, WorldGen.Biome.PLATEAU, WorldGen.Biome.REDWOOD]):
			continue
		if Vector2(p.x - w.spawn_pos.x, p.z - w.spawn_pos.z).length() < 90.0:
			continue
		var close := false
		for o in bots:
			if o != b and o.base.x >= 0.0 and Vector2(p.x - o.base.x, p.z - o.base.z).length() < (13.0 if near_tribe else 45.0):
				close = true
		if close:
			continue
		var wd := 999.0
		for s in water_spots:
			wd = minf(wd, Vector2(s.x - p.x, s.z - p.z).length())
		var sc := -wd - float(abs(h - 4.0)) * 2.0
		if sc > bs:
			bs = sc
			best = p
	if best.x < 0.0:
		_explore(b)
		return
	var bx := floorf(best.x / 2.5) * 2.5 + 1.25
	var bz := floorf(best.z / 2.5) * 2.5 + 1.25
	b.base = Vector3(bx, w.gen.height_at(bx, bz), bz)
	var style := _rng.randi() % 4
	if (str(b.name) == "Caio" or int(b.level) >= 12) and int(b.know) >= 3 and _rng.randf() < 0.7:
		style = 4 + _rng.randi() % 2  # Caio (o mais esperto) e bots experientes constroem MANSÕES
	if bool(b.get("want_mansion", false)):
		style = 4 + _rng.randi() % 2
		b.want_mansion = false
	b.bpl = _blueprint(bx, bz, style)
	b.style = style
	b.bidx = 0
	b.bdone = false
	b.bfail = 0
	b.label = "Escolhendo onde construir"
	_log(b, "Escolheu um terreno para %s" % ("uma MANSÃO" if style >= 4 else "a casa"))

func _blueprint(bx: float, bz: float, style: int = 0) -> Array:
	var dims := [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(2, 3), Vector2i(4, 3), Vector2i(4, 4)]
	var d: Vector2i = dims[style % dims.size()]
	var cells: Array = []
	for j in d.y:
		for i in d.x:
			cells.append(Vector2(bx + float(i) * 2.5, bz + float(j) * 2.5))
	var pl := []
	for c in cells:
		pl.append(["fundacao", c.x, c.y])
	var dirs := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]
	var door_cell: Vector2 = Vector2(bx + float(d.x / 2) * 2.5, bz + float(d.y - 1) * 2.5)
	for c in cells:
		for dr in dirs:
			var nb: Vector2 = c + dr * 2.5
			if cells.has(nb):
				continue
			var e: Vector2 = c + dr * 1.25
			if c == door_cell and dr == Vector2(0, 1):
				pl.append(["porta", e.x, e.y])
			else:
				pl.append(["parede", e.x, e.y])
	for c in cells:
		pl.append(["teto", c.x, c.y])
	var last: Vector2 = cells[cells.size() - 1]
	pl.append(["cama", last.x, last.y])
	pl.append(["bau", cells[0].x + 0.4, cells[0].y - 0.4])
	pl.append(["bancada", cells[1].x, cells[1].y + 0.3] if cells.size() > 1 else ["bancada", cells[0].x, cells[0].y + 0.3])
	pl.append(["fogueira", bx - 2.2, bz + 1.5])
	if style >= 4:
		# MANSÃO: mais quartos (camas), mais baús, outra bancada e fogueiras dos dois lados da entrada
		pl.append(["cama", cells[d.x - 1].x, cells[d.x - 1].y])
		pl.append(["cama", cells[cells.size() - d.x].x, cells[cells.size() - d.x].y])
		pl.append(["bau", cells[d.x - 1].x - 0.4, cells[d.x - 1].y - 0.4])
		pl.append(["bau", cells[cells.size() - 1].x - 0.4, cells[cells.size() - 1].y - 0.4])
		pl.append(["bancada", cells[2].x, cells[2].y + 0.3])
		pl.append(["fogueira", bx + float(d.x) * 2.5 + 0.2, bz + 1.5])
	if style >= 1:
		# quintal cercado, com abertura na frente da porta
		var x0 := bx - 1.25 - 3.4
		var x1 := bx + float(d.x - 1) * 2.5 + 1.25 + 3.4
		var z0 := bz - 1.25 - 3.4
		var z1 := bz + float(d.y - 1) * 2.5 + 1.25 + 3.4
		var gate_x: float = door_cell.x
		var x := x0 + 1.1
		while x < x1:
			pl.append(["cerca", x, z0, 0.0])
			if absf(x - gate_x) > 2.6:
				pl.append(["cerca", x, z1, 0.0])
			x += 2.2
		var z := z0 + 2.2
		while z < z1 - 1.0:
			pl.append(["cerca", x0, z, PI * 0.5])
			pl.append(["cerca", x1, z, PI * 0.5])
			z += 2.2
	return pl

## Cozinha de verdade na fogueira de casa: ensopado, sopa de frutas e ração para os bichos domados (pendência 53).
const COOK_LIST := [["ensopado_carne", 3], ["sopa_fruta", 3], ["racao_dino", 4]]

func _cook_step(b: Dictionary) -> bool:
	var inv: Inventory = b.inv
	for c in COOK_LIST:
		var rid: String = c[0]
		var r := Data.recipe(rid)
		if r.is_empty() or int(b.level) < int(r.get("level", 1)) or inv.count(rid) >= int(c[1]):
			continue
		if rid == "racao_dino" and (b.pets as Array).is_empty():
			continue
		if not _can_craft(b, rid):
			continue
		if Vector2(b.pos.x - b.base.x, b.pos.z - b.base.z).length() > 7.0:
			b.goal = "explore"
			b.tpos = _base_center(b)
			b.label = "Voltando para casa para cozinhar"
			return true
		return _craft(b, rid)
	# faltam frutas para as receitas? colhe mais de vez em quando
	if inv.count("fruta") < 6 and int(b.level) >= 2 and _rng.randf() < 0.3:
		_gather(b, "fruta")
		return true
	return false

func _should_relocate(b: Dictionary) -> bool:
	if b.base.x < 0.0 or float(b.built_t) <= 0.0 or w.play_time - float(b.built_t) < 480.0:
		return false
	if int(b.get("phase", 0)) in [PH_PREP, PH_TAME, PH_PEN, PH_FLY, PH_SEEK, PH_WAIT] and bool(b.seeker) and not bool(b.joined):
		return false
	var trees := 0
	for i in w.field.query_near(b.base, 70.0):
		if int(w.field.rtype[i]) == 0 and w.field.alive[i] == 1:
			trees += 1
	return trees < 5

## Limpeza: peças soltas do bot (fogueira/bancada/caixa de um acampamento antigo) longe da casa atual e longe do cercado são demolidas; ele recupera metade do material.
func _cleanup_strays(b: Dictionary) -> int:
	var removed := 0
	var center := _base_center(b)
	var pen: Vector3 = b.pen
	var inv: Inventory = b.inv
	for sid in w.structures.keys():
		var st: Dictionary = w.structures[sid]
		if int(st.get("owner", -1)) != int(b.id):
			continue
		var pos: Vector3 = st.pos
		if Vector2(pos.x - center.x, pos.z - center.z).length() <= 16.0:
			continue
		if pen.x >= 0.0 and Vector2(pos.x - pen.x, pos.z - pen.z).length() <= 22.0:
			continue
		var cost: Dictionary = Data.structures[st.type].cost
		w.demolish(int(sid), true)
		if not w.structures.has(sid):
			removed += 1
			for k in cost:
				inv.add(k, maxi(1, int(cost[k]) / 2))
	if removed > 0:
		_log(b, "Demoliu %d peça(s) velha(s) que não usava mais e recuperou metade do material" % removed)
		_thought(b, "Esse acampamento antigo só ocupa espaço. Demolir e reaproveitar a madeira.")
	return removed

func _abandon_base(b: Dictionary) -> void:
	var removed := 0
	for kinds in [["roof"], ["door", "wall"], ["free"], ["foundation"]]:
		for sid in w.structures.keys():
			var st: Dictionary = w.structures[sid]
			if int(st.get("owner", -1)) != int(b.id):
				continue
			var k := str(Data.structures[st.type].kind)
			var group := "free" if not (k in ["roof", "door", "wall", "foundation"]) else k
			if kinds.has(group):
				w.demolish(int(sid), true)
				removed += 1
	_log(b, "A região ficou sem madeira: demoliu a casa antiga (%d peças) para construir uma nova em outro lugar" % removed)
	_thought(b, "Não vale a pena manter uma casa onde não tem mais recurso. Vou demolir e recomeçar em outro lugar.")
	b.base = Vector3(-1, -1, -1)
	b.bdone = false
	b.bpl = []
	b.bidx = 0
	b.built_t = 0.0

func _base_center(b: Dictionary) -> Vector3:
	return Vector3(float(b.base.x) + 1.25, float(b.base.y), float(b.base.z) + 1.25)

func _build_step(b: Dictionary) -> void:
	if int(b.bidx) >= (b.bpl as Array).size():
		b.bdone = true
		b.built_t = w.play_time
		var tr: Dictionary = tribes.get(int(b.tribe), {})
		if not tr.is_empty() and tr.base.x < 0.0:
			tr.base = b.base
		return
	var e: Array = b.bpl[int(b.bidx)]
	var cost: Dictionary = Data.structures[str(e[0])].cost
	if not _need(b, cost):
		return
	b.goal = "build"
	b.tpos = Vector3(float(e[1]), w.gen.height_at(float(e[1]), float(e[2])), float(e[2]))
	b.label = "Construindo casa"

# ------------------------------------------------------------------ caça e doma
func _pick_prey(b: Dictionary, for_hides: bool) -> int:
	var pw := _power(b)
	var best := -1
	var bd := 1e9
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		if bool(r.tamed):
			continue
		var sp: Dictionary = Data.species[r.sid]
		var d := Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length()
		if d > 170.0:
			continue
		var hostile: bool = str(sp.temper) in ["aggressive", "extreme", "night", "territorial", "hot"]
		if float(sp.power) > pw - (0.5 if hostile else 0.0) or float(sp.length) > 12.0 or bool(sp.flying):
			continue
		var sc := d + (60.0 if hostile else 0.0) - (30.0 if for_hides and float(sp.length) > 5.0 else 0.0)
		if sc < bd:
			bd = sc
			best = int(rid)
	return best

func _start_hunt(b: Dictionary) -> void:
	var rid := _pick_prey(b, true)
	if rid < 0:
		_explore(b)
		return
	b.goal = "hunt"
	b.trec = rid
	b.label = "Caçando %s (a %d m)" % [Data.species[w.recs[rid].sid].name, int(Vector2(w.recs[rid].pos.x - b.pos.x, w.recs[rid].pos.z - b.pos.z).length())]

func _pick_tame(b: Dictionary) -> int:
	var best := -1
	var bd := 1e9
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		var sp: Dictionary = Data.species[r.sid]
		if bool(r.tamed) or not bool(sp.passive) or int(r.lvl) > 24 or bool(sp.flying) or float(sp.length) < 1.0:
			continue
		var d := Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length()
		if d < 220.0 and d < bd:
			bd = d
			best = int(rid)
	return best

func _tame_need(r: Dictionary) -> int:
	var sp: Dictionary = Data.species[r.sid]
	return mini(40, 2 + int(int(r.lvl) * 0.5 * (float(sp.hp) / 150.0 + 0.4)))

func _start_tame(b: Dictionary) -> void:
	var rid := _pick_tame(b)
	if rid < 0:
		return
	var need := _tame_need(w.recs[rid])
	var fruits := (b.inv as Inventory).count("fruta") + (b.inv as Inventory).count("fruta_assada")
	if fruits < mini(need, 30):
		_gather(b, "fruta")
		return
	b.goal = "tame"
	b.trec = rid
	b.feed_t = 0.0
	b.hunts = 0
	b.label = "Domando %s" % Data.species[w.recs[rid].sid].name

# ------------------------------------------------------------------ ação
func _move(b: Dictionary, tp: Vector3, spd_in: float, dt: float, stop: float) -> bool:
	var spd := spd_in * (1.0 + 0.02 * float(b.attr.speed))
	var dx := float(tp.x) - float(b.pos.x)
	var dz := float(tp.z) - float(b.pos.z)
	var dist := sqrt(dx * dx + dz * dz)
	if dist <= stop + 0.06:   # folga: sem ela o bot chegava a 'stop' + 0,0000001 e ficava andando 0 m para sempre (nunca bebia/colhia)
		b.speed = 0.0
		return true
	var step := minf(dist - stop, spd * dt)
	var dir := Vector2(dx, dz) / dist
	var ok := false
	for ang in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7]:
		var dd := dir.rotated(ang)
		var nx: float = float(b.pos.x) + dd.x * step
		var nz: float = float(b.pos.z) + dd.y * step
		var mx: float = float(b.pos.x) + dd.x * step * 0.5
		var mz: float = float(b.pos.z) + dd.y * step * 0.5
		var h := w.gen.height_at(nx, nz)
		var hm := w.gen.height_at(mx, mz)
		if h > 0.05 and hm > 0.05 and h - float(b.pos.y) < 1.4:
			b.pos = Vector3(nx, h, nz)
			b.yaw = atan2(dd.x, dd.y)
			ok = true
			break
	if ok:
		b.walked = float(b.walked) + step
	b.stuck = 0.0 if ok else float(b.stuck) + dt
	if float(b.stuck) > 5.0:
		b.stuck = 0.0
		b.tres = -1
		if str(b.goal) in ["seek", "deliver", "follow", "wait"]:
			var a2 := _rng.randf() * TAU
			var dp := Vector3(float(b.pos.x) + cos(a2) * 60.0, 0, float(b.pos.z) + sin(a2) * 60.0)
			dp.x = clampf(dp.x, 8.0, WorldGen.WORLD - 8.0)
			dp.z = clampf(dp.z, 8.0, WorldGen.WORLD - 8.0)
			b.tpos = dp
			b.detour = 8.0
		else:
			b.goal = "idle"
	b.speed = spd if ok else 0.0
	return false

func _act(b: Dictionary, dt: float, tod: float) -> void:
	var inv: Inventory = b.inv
	b.sleeping = false
	match str(b.goal):
		"idle":
			b.speed = 0.0
			if float(b.think_t) > 0.4:
				b.think_t = 0.2
		"explore":
			if _move(b, b.tpos, SPEED, dt, 3.0):
				b.goal = "idle"
		"flee":
			b.flee_t = float(b.flee_t) - dt
			_move(b, b.tpos, SPEED * 1.45, dt, 1.0)
			if float(b.flee_t) <= 0.0:
				b.goal = "idle"
		"rest":
			b.speed = 0.0
			b.hp = minf(float(b.hpmax), float(b.hp) + 2.0 * dt)
			if float(b.hp) >= float(b.hpmax) * 0.8:
				b.goal = "idle"
		"drink":
			if _move(b, b.tpos, SPEED, dt, 2.0):
				b.water = minf(100.0, float(b.water) + 35.0 * dt)
				if float(b.act_t) <= 0.0:
					b.act_t = 1.0
					b.fx = "eat"
					b.fx_t = 0.45
				if float(b.water) >= 95.0:
					b.goal = "idle"
					_log(b, "Bebeu água até matar a sede")
		"eat":
			b.speed = 0.0
			if float(b.act_t) <= 0.0:
				var picks := ["carne_assada", "fruta_assada", "carne_crua", "fruta"]
				var done := true
				for it in picks:
					if inv.count(it) > 0:
						inv.remove(it, 1)
						b.food = minf(100.0, float(b.food) + float(Data.items[it].food))
						_log(b, "Comeu %s" % str(Data.items[it].name))
						b.water = minf(100.0, float(b.water) + float(Data.items[it].get("water", 0.0)))
						b.act_t = 1.0
						b.fx = "eat"
						b.fx_t = 0.45
						done = false
						break
				if done or float(b.food) >= 92.0:
					b.goal = "idle"
		"sleep":
			if _move(b, b.tpos, SPEED, dt, 2.5):
				b.sleeping = true
				if tod > 5.0 and tod < 20.0:
					b.goal = "idle"
		"gather":
			var rid := int(b.tres)
			if rid < 0 or w.field.alive[rid] == 0:
				b.goal = "idle"
			elif _move(b, b.tpos, SPEED, dt, 1.6 + w.field.rscale[rid]):
				if float(b.act_t) <= 0.0:
					b.act_t = 0.9
					_harvest(b, rid)
		"build":
			if int(b.bidx) >= (b.bpl as Array).size():
				b.goal = "idle"
			elif _move(b, b.tpos, SPEED, dt, 4.0):
				if float(b.act_t) <= 0.0:
					var e: Array = b.bpl[int(b.bidx)]
					var raw := Vector3(float(e[1]), w.gen.height_at(float(e[1]), float(e[2])), float(e[2]))
					var sid := w.place_structure_for(inv, str(e[0]), raw, float(e[3]) if e.size() > 3 else 0.0, b.pos, int(b.id))
					b.act_t = 2.2
					b.fx = "build"
					b.fx_t = 0.45
					if sid >= 0:
						_log(b, "Construiu: %s" % Data.structures[str(e[0])].name)
						b.bidx = int(b.bidx) + 1
						b.bfail = 0
						_xp(b, 6)
					else:
						b.bfail = int(b.bfail) + 1
						if int(b.bfail) > 3:
							b.bidx = int(b.bidx) + 1
							b.bfail = 0
					if int(b.bidx) >= (b.bpl as Array).size():
						b.bdone = true
						b.built_t = w.play_time
						var tr: Dictionary = tribes.get(int(b.tribe), {})
						if not tr.is_empty() and tr.base.x < 0.0:
							tr.base = b.base
						b.goal = "idle"
		"hunt":
			_act_hunt(b, dt)
		"tame":
			_act_tame(b, dt)
		"kotame":
			_act_kotame(b, dt)
		"talk":
			b.speed = 0.0
			var pp := w.player.global_position
			b.yaw = atan2(pp.x - float(b.pos.x), pp.z - float(b.pos.z))
		"follow":
			_act_follow(b, dt)
		"stay":
			b.speed = 0.0
		"pen":
			_act_pen(b, dt)
		"seek", "deliver":
			var pp2 := w.player.global_position
			if float(b.detour) > 0.0:
				b.detour = float(b.detour) - dt
				_move(b, b.tpos, SPEED * 1.15, dt, 3.0)
			elif _move(b, pp2, SPEED * (2.6 if _has_flyer(b) else 1.15), dt, 12.0):
				_arrived_at_player(b)
		"wait":
			var pp3 := w.player.global_position
			b.wait_t = float(b.wait_t) + dt
			if _pd(b) > 9.0:
				_move(b, pp3, SPEED * 1.1, dt, 5.0)
			else:
				b.speed = 0.0
				b.yaw = atan2(pp3.x - float(b.pos.x), pp3.z - float(b.pos.z))
			if float(b.say_t) <= 0.0 and not bool(b.joined):
				speak(b, "Ei, você! Me dá um minuto? Aperte Usar quando estiver olhando pra mim.", false)
			if float(b.wait_t) > 480.0 and str(b.goal) == "wait" and str(b.mission) == "":
				b.wait_t = 0.0

func _prey_pos(r: Dictionary) -> Vector3:
	if r.node != null and is_instance_valid(r.node):
		return (r.node as Creature).position
	return r.pos

func _act_hunt(b: Dictionary, dt: float) -> void:
	var r: Dictionary = w.recs.get(int(b.trec), {})
	if r.is_empty():
		b.goal = "idle"
		return
	var tp := _prey_pos(r)
	if not _move(b, tp, SPEED * 1.15, dt, 2.6):
		return
	if float(b.act_t) > 0.0:
		return
	b.act_t = 1.0
	b.fx = "hit"
	b.fx_t = 0.45
	var sp: Dictionary = Data.species[r.sid]
	_log(b, "Atacou %s" % str(sp.name))
	var dmg := (26.0 if b.weapon == "lanca" else (9.0 if b.has_axe else 4.0)) * _rng.randf_range(0.8, 1.2) * (1.0 + float(b.level) * 0.03 + 0.06 * float(b.attr.melee))
	var killed := false
	if r.node != null and is_instance_valid(r.node):
		var c: Creature = r.node
		c.set_meta("bot_kill", true)
		c.on_hit(b.pos, dmg, 0.0)
		killed = c.state == Creature.S.DEAD
	else:
		if float(r.hp) < 0.0:
			r.hp = float(sp.hp) * (1.0 + (int(r.lvl) - 1) * 0.055)
		r.hp = float(r.hp) - dmg
		killed = float(r.hp) <= 0.0
		if killed:
			w.recs.erase(int(b.trec))
			w._zone_respawn.append([str(r.zone), w.play_time + 150.0])
	if float(sp.dmg) > 0.0 and (str(sp.temper) in ["aggressive", "extreme", "night", "territorial", "hot"] or bool(sp.fight)):
		b.hp = float(b.hp) - float(sp.dmg) * 0.55 * (1.0 - _armor_def(b)) * _rng.randf_range(0.4, 1.0)
		if float(b.hp) < float(b.hpmax) * 0.35:
			b.goal = "flee"
			b.flee_t = 8.0
			b.tpos = b.pos + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized() * 60.0
			return
	if killed:
		for k in sp.drops:
			(b.inv as Inventory).add(k, int(sp.drops[k]) + int(int(r.lvl) / 8))
		b.hunts = int(b.hunts) + 1
		_xp(b, 12 + int(r.lvl))
		b.goal = "idle"
		b.label = "Esfolando a caça"
		_log(b, "Caçou %s" % str(sp.name))
		_thought(b, _pick_new(b, T_KILL))

func _act_tame(b: Dictionary, dt: float) -> void:
	var r: Dictionary = w.recs.get(int(b.trec), {})
	if r.is_empty() or bool(r.tamed):
		b.goal = "idle"
		return
	var tp := _prey_pos(r)
	if not _move(b, tp, SPEED, dt, 2.8):
		return
	b.feed_t = float(b.feed_t) - dt
	if float(b.feed_t) > 0.0:
		return
	var sp: Dictionary = Data.species[r.sid]
	var inv: Inventory = b.inv
	var item := "fruta_assada" if inv.count("fruta_assada") > 0 else ("fruta" if inv.count("fruta") > 0 else "")
	if item == "":
		b.goal = "idle"
		return
	inv.remove(item, 1)
	b.feed_t = maxf(2.0, float(sp.interval) * 0.45)
	b.fx = "eat"
	b.fx_t = 0.45
	r.fed = int(r.fed) + 1
	if int(r.fed) % 3 == 0:
		_log(b, "Alimentou %s (%d/%d)" % [str(sp.name), int(r.fed), _tame_need(r)])
	r.te = maxf(0.0, float(r.te) - 0.012)
	if int(r.fed) >= _tame_need(r):
		r.tamed = true
		r.owner = int(b.id)
		r.follow = true
		r.name = "%s de %s" % [str(sp.name), str(b.name)]
		var bonus := int(int(r.lvl) * float(r.te) * 0.5)
		r.lvl = int(r.lvl) + bonus
		r.bonus = bonus
		if r.node != null and is_instance_valid(r.node):
			(r.node as Creature).apply_rec(r)
		(b.pets as Array).append(int(b.trec))
		_xp(b, 40)
		b.goal = "idle"
		b.label = "Domou %s" % str(sp.name)
		_on_tamed(b, int(b.trec))
		if w.player != null and Vector2(r.pos.x - w.player.global_position.x, r.pos.z - w.player.global_position.z).length() < 130.0:
			w.toast.emit("%s domou um(a) %s!" % [str(b.name), str(sp.name)], "info")

# ------------------------------------------------------------------ morte e social
func _die(b: Dictionary, sim: bool) -> void:
	var items := {}
	for s in (b.inv as Inventory).slots:
		if not s.is_empty():
			items[s.id] = int(items.get(s.id, 0)) + int(s.n)
	if not items.is_empty() and not sim:
		w._make_container("bag", "Mochila de %s" % str(b.name), b.pos, items, 600.0)
	b.inv = Inventory.new(30, 400.0)
	b.armor = {"head": 0, "chest": 0, "legs": 0, "feet": 0}
	b.has_axe = false
	b.has_pick = false
	b.weapon = ""
	b.goal = "idle"
	b.respawn_in = 90.0
	b.sleeping = false
	if b.actor != null:
		(b.actor as Node3D).queue_free()
		b.actor = null
	if not sim and w.player != null and Vector2(b.pos.x - w.player.global_position.x, b.pos.z - w.player.global_position.z).length() < 150.0:
		w.toast.emit("%s morreu." % str(b.name), "info")

func _respawn(b: Dictionary) -> void:
	var tr: Dictionary = tribes.get(int(b.tribe), {})
	var p: Vector3 = _base_center(b) if b.bdone and b.base.x >= 0.0 else (tr.base if not tr.is_empty() and tr.base.x >= 0.0 else Vector3(-1, -1, -1))
	if p.x < 0.0 and water_spots.size() > 0:
		p = water_spots[_rng.randi() % water_spots.size()]
	b.pos = p
	b.hp = float(b.hpmax)
	b.food = 70.0
	b.water = 70.0
	b.goal = "idle"
	b.respawn_in = -1.0

func _social(sim: bool) -> void:
	for i in bots.size():
		var a: Dictionary = bots[i]
		if float(a.respawn_in) >= 0.0 or not bool(a.social):
			continue
		for j in range(i + 1, bots.size()):
			var o: Dictionary = bots[j]
			if float(o.respawn_in) >= 0.0 or not bool(o.social) or int(a.tribe) == int(o.tribe) and int(a.tribe) >= 0:
				continue
			if int(a.tribe) == PTRIBE or int(o.tribe) == PTRIBE or bool(a.joined) or bool(o.joined):
				continue
			if Vector2(a.pos.x - o.pos.x, a.pos.z - o.pos.z).length() > 32.0:
				continue
			var ta := int(a.tribe)
			var to := int(o.tribe)
			if ta < 0 and to < 0:
				ta = _next_tribe
				_next_tribe += 1
				tribes[ta] = {"id": ta, "name": "Tribo %s" % TRIBE_NAMES[ta % TRIBE_NAMES.size()], "base": Vector3(-1, -1, -1)}
				a.tribe = ta
				o.tribe = ta
				if not sim and w.player != null and Vector2(a.pos.x - w.player.global_position.x, a.pos.z - w.player.global_position.z).length() < 160.0:
					w.toast.emit("%s e %s formaram a %s." % [str(a.name), str(o.name), str(tribes[ta].name)], "info")
			elif ta >= 0 and to < 0:
				o.tribe = ta
			elif ta < 0 and to >= 0:
				a.tribe = to
			else:
				for x in bots:
					if int(x.tribe) == to:
						x.tribe = ta
				tribes.erase(to)
			for x2 in [a, o]:
				var tr: Dictionary = tribes.get(int(x2.tribe), {})
				if not tr.is_empty() and tr.base.x < 0.0:
					for m in bots:
						if int(m.tribe) == int(x2.tribe) and m.bdone:
							tr.base = m.base

# ------------------------------------------------------------------ corpos
func _make_actor(b: Dictionary) -> void:
	var n := Node3D.new()
	var rig := GlbHuman.build_or_old(GlbHuman.variant_for(str(b.name), int(b.id)), false)
	n.add_child(rig)
	n.set_meta("rig", rig)
	var anim := HumanAnimator.new()
	anim.setup(rig)
	n.set_meta("anim", anim)
	var lab := Label3D.new()
	lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lab.no_depth_test = true
	lab.pixel_size = 0.008
	lab.font_size = 44
	lab.outline_size = 10
	lab.position = Vector3(0, 2.2, 0)
	lab.visibility_range_end = 40.0
	n.add_child(lab)
	n.set_meta("label", lab)
	w.add_child(n)
	n.position = b.pos
	b.actor = n

func _tool_for(b: Dictionary) -> String:
	match str(b.goal):
		"gather":
			var rid := int(b.tres)
			if rid >= 0:
				var t := int(w.field.rtype[rid])
				return "tool_axe" if t == 0 and b.has_axe else ("tool_pick" if t == 1 and b.has_pick else "")
		"hunt", "flee": return "tool_spear" if b.weapon == "lanca" else ("tool_club" if b.weapon == "clava" else "")
		"build": return "tool_club"
	return ""

func _update_actor(b: Dictionary, dt: float) -> void:
	var n: Node3D = b.actor
	n.position = b.pos
	var rig: Node3D = n.get_meta("rig")
	rig.rotation.y = lerp_angle(rig.rotation.y, float(b.yaw), clampf(dt * 10.0, 0.0, 1.0))
	var anim: HumanAnimator = n.get_meta("anim")
	var goal := str(b.goal)
	anim.update(dt, {"speed": float(b.speed), "crouch": goal == "gather" and int(b.tres) >= 0 and int(w.field.rtype[int(b.tres)]) in [2, 3] and float(b.speed) < 0.3, "sleep": b.sleeping, "swim": false, "air": false,
		"action": str(b.fx), "action_t": float(b.fx_t), "pitch": 0.0})
	var lab: Label3D = n.get_meta("label")
	var tr: Dictionary = tribes.get(int(b.tribe), {})
	lab.text = "%s%s" % [str(b.name), (" • " + str(tr.name)) if not tr.is_empty() else ""]
	lab.modulate = Color(0.6, 0.85, 1.0)
	var want := _tool_for(b)
	if n.get_meta("tool", "") != want:
		n.set_meta("tool", want)
		var old: Node = n.get_meta("held", null)
		if old != null and is_instance_valid(old):
			old.queue_free()
		if want != "":
			var m := VoxelModel.instantiate(want, false)
			GlbHuman.hold(rig, m, want)
			n.set_meta("held", m)
		else:
			n.set_meta("held", null)

func find_actor(origin: Vector3, dir: Vector3, maxd: float) -> Dictionary:
	var best := {}
	var bt := 1e9
	for b in bots:
		if b.actor == null:
			continue
		var c: Vector3 = b.pos + Vector3(0, 0.95, 0)
		var t := (c - origin).dot(dir)
		if t > 0.0 and t < maxd + 6.0 and (c - (origin + dir * t)).length() < 0.9 and t < bt:
			bt = t
			best = {"id": int(b.id), "name": str(b.name), "t": t, "dist": Vector2(b.pos.x - w.player.global_position.x, b.pos.z - w.player.global_position.z).length()}
	return best

func info(id: int) -> Dictionary:
	for b in bots:
		if int(b.id) == id:
			var tr: Dictionary = tribes.get(int(b.tribe), {})
			return {"name": str(b.name), "tribe": str(tr.name) if not tr.is_empty() else "Sem tribo", "level": int(b.level), "hp": float(b.hp), "hpmax": float(b.hpmax), "goal": str(b.label),
				"pets": (b.pets as Array).size(), "base": bool(b.bdone), "power": _power(b), "joined": bool(b.joined)}
	return {}

func greet(id: int) -> void:
	var i := info(id)
	if i.is_empty():
		return
	w.toast.emit("%s (%s) — Nv %d. %s." % [i.name, i.tribe, i.level, i.goal], "info")


# ------------------------------------------------------------------ conversa e relação com o jogador
func _bot(id: int) -> Dictionary:
	for b in bots:
		if int(b.id) == id:
			return b
	return {}

func _pd(b: Dictionary) -> float:
	if w.player == null:
		return 1e9
	var pp := w.player.global_position
	return Vector2(float(b.pos.x) - pp.x, float(b.pos.z) - pp.z).length()

func speak(b: Dictionary, text: String, force: bool) -> void:
	if not force and float(b.say_t) > 0.0:
		return
	b.say_t = 12.0
	if w.player != null and _pd(b) < 70.0:
		w.npc_speech.emit(int(b.id), str(b.name), text)

## O jogador fez um emote: sobreviventes por perto reagem (e o afeto da Lúcia cresce um pouco).
func on_player_emote(pos: Vector3, kind: String) -> void:
	var rep := {
		"emote_oi": ["Oi, oi! Que bom te ver!", "Eita, um aceno! Oi!", "Oi! Estava com saudade de gente."],
		"emote_ajuda": ["Calma, estou indo!", "Aguenta aí, já chego!", "Quem te atacou?!"],
		"emote_venha": ["Já estou indo!", "Tá bom, tô chegando.", "Esperando você me chamar, vou lá!"],
		"emote_legal": ["Gostei! Mandou bem.", "Boa! Isso aí.", "Também achei!"],
		"emote_perigo": ["Perigo?! Onde?!", "Ai, ai... vou ficar de olho.", "Sai da frente, vou me esconder!"],
		"emote_obrig": ["De nada! Estamos juntos.", "Disponha, parceiro.", "Imagina, é um prazer."],
		"emote_danca": ["Hahaha! Que dança é essa?", "Você dança melhor que eu!", "Bora fazer uma festa na tribo!"],
		"emote_rir": ["Hehe, você me fez rir também.", "Rá! Boa essa.", "Seu riso é contagiante."],
	}
	var lines: Array = rep.get(kind, ["Oi!"])
	var best: Dictionary = {}
	var bd := 28.0
	for b in bots:
		if float(b.respawn_in) >= 0.0:
			continue
		var d := Vector2(float(b.pos.x) - pos.x, float(b.pos.z) - pos.z).length()
		if d < bd:
			bd = d
			best = b
	if best.is_empty():
		return
	best.love = mini(100, int(best.love) + 1)
	speak(best, _pickr(best, lines), true)
	if kind == "emote_venha" and bool(best.joined):
		best.cmd = "follow"

func _ambient(b: Dictionary) -> void:
	var lines: Array = []
	if _once(b, "hello") and not bool(b.seeker):
		speak(b, ["Ei! Você aí! Posso ajudar em algo?", "Opa, outro sobrevivente!"][_rng.randi() % 2], false)
		return
	match str(b.goal):
		"gather": lines = ["Preciso de mais %s." % str(b.want), "Esse lugar tem bastante recurso.", "Trabalho duro, mas compensa."]
		"build": lines = ["Quase pronta essa casa!", "Mais uma parede e eu termino.", "Um lar seguro faz toda a diferença."]
		"hunt": lines = ["Vou pegar aquele bicho!", "Fique quieto, jantar..."]
		"kotame", "tame": lines = ["Calma, bonitão... não vou te machucar.", "Domar dá trabalho, mas vale a pena."]
		"flee": lines = ["Corre!!", "Isso é perigoso demais!"]
		"explore", "idle": lines = ["Será que tem mais alguém nessa ilha?", "Hoje o céu está lindo."]
		"follow": lines = ["Estou de olho nos arredores.", "Pra onde vamos agora?"]
	if not lines.is_empty():
		speak(b, lines[_rng.randi() % lines.size()], false)

func _norm(t: String) -> String:
	var s := t.to_lower()
	for pr in [["á", "a"], ["à", "a"], ["â", "a"], ["ã", "a"], ["é", "e"], ["ê", "e"], ["í", "i"], ["ó", "o"], ["ô", "o"], ["õ", "o"], ["ú", "u"], ["ç", "c"]]:
		s = s.replace(pr[0], pr[1])
	return s

func _has(s: String, words: Array) -> bool:
	for wd in words:
		if s.contains(str(wd)):
			return true
	return false

func end_talk(id: int) -> void:
	var b := _bot(id)
	if not b.is_empty():
		b.talk_t = 0.5

func first_line(id: int) -> String:
	var b := _bot(id)
	if b.is_empty():
		return ""
	b.talk_t = 30.0
	b.goal = "talk"
	b.speed = 0.0
	b.met = int(b.met) + 1
	var line := ""
	if bool(b.joined):
		line = ["Pronto, chefe! O que precisa?", "Na escuta! Qual é o plano?"][_rng.randi() % 2]
	elif int(b.offer) >= 0:
		line = "Olha só o que eu domei! Quer ficar com ele?"
	elif bool(b.seeker) and int(b.phase) in [PH_SEEK, PH_WAIT]:
		line = "Finalmente te achei! Atravessei a ilha com meu dinossauro voador. Tenho casa, armas e muita história pra contar. Que tal formarmos uma tribo?"
	else:
		var g := ["Opa! Faz tempo que não vejo ninguém por aqui.", "Oi! Eu sou %s. Estou tentando sobreviver nesta ilha." % str(b.name), "Cuidado por aí... tem bicho perigoso demais."]
		line = g[(int(b.id) + int(b.met)) % g.size()]
	speak(b, line, true)
	return line

func phrases(id: int) -> Array:
	var b := _bot(id)
	var out: Array = []
	if b.is_empty():
		return out
	if int(b.offer) >= 0:
		out.append("Aceito o dinossauro!")
	if bool(b.joined):
		out.append_array(["Siga-me", "Espere aqui", "Volte ao trabalho", "Domar um dinossauro", "Fabrique flechas narcóticas", "Me dê seus itens", "O que você está fazendo?", "Você está fora da tribo"])
	else:
		out.append_array(["Oi!", "O que você está fazendo?", "Entre na minha tribo"])
	if bool(b.seeker) and int(b.phase) == PH_WAIT:
		out.append("Não, obrigado")
	out.append("Tchau")
	return out

func _status_line(b: Dictionary) -> String:
	var t := "Agora estou %s." % str(b.label).to_lower()
	t += " Nível %d" % int(b.level)
	if (b.pets as Array).size() > 0 or bool(b.pen_done):
		t += ", com um dino domado"
	if bool(b.bdone):
		t += " e uma casinha pronta"
	return t + "."


# ------------------------------------------------------------------ conversa livre (responde a qualquer assunto)
const STOP := ["a", "o", "e", "de", "da", "do", "em", "um", "uma", "que", "pra", "para", "com", "por", "se", "te", "me", "eu", "voce", "vc", "tu", "meu", "minha", "seu", "sua", "e", "ou", "mas", "nao", "sim", "ja", "so", "tambem", "muito", "mais", "como", "isso", "esse", "essa", "ela", "ele", "ta", "ai", "la", "aqui", "ser", "tem", "tudo", "uns", "umas", "no", "na", "nos", "das", "dos", "ao", "pro"]
const R_GREET := ["Oi, %s! Que bom falar com você.", "Olá! Eu já estava pensando em você.", "E aí! Chegou na hora certa, eu estava entediada.", "Oi oi! Como está o seu dia?", "Opa! Pode falar, sou toda ouvidos."]
const R_HOW := ["Estou bem! Cansada, mas feliz de estar viva nesse mundo maluco. E você?", "Melhor agora que você apareceu. Como você está?", "Vou levando: um dia de cada vez, uma árvore de cada vez. E você?", "Hoje estou animada! Descobri coisas novas. E por aí?"]
const R_NAME := ["Eu sou %s! Acordei nessa ilha sem saber de nada e fui aprendendo sozinha. E você?", "Me chamo %s. Sobrevivente, curiosa e meio teimosa.", "%s! Prazer em te conhecer de verdade."]
const R_GAME := ["Pois é... descobri que isso aqui é um jogo inspirado em ARK. Estranho pensar que alguém me controla... ou será que não?", "Às vezes eu penso que sou só código. Mas se for, é um código com sentimentos, tá?", "Se isso é um jogo, você é o jogador e eu sou a personagem que decidiu viver de verdade.", "Se eu soubesse quem criou esse mundo, pedia mais frutas perto da água."]
const R_COMP := ["Aww, obrigada! Você sabe fazer a gente corar até em código.", "Nossa, que fofo! Guardei isso com carinho.", "Você é gentil demais. Assim eu me acostumo!", "Hihi, obrigada! Você também é incrível."]
const R_LOVE0 := ["Calma, calma! A gente mal se conhece... mas gostei de ouvir.", "Haha, você é direto! Vamos com calma, sobrevivente.", "Fiquei vermelha agora. Me dá um tempinho pra pensar, tá?"]
const R_LOVE1 := ["Eu também gosto muito de conversar com você. Você me faz sentir menos sozinha.", "Sabe? Você é a melhor coisa que aconteceu nessa ilha.", "Acho que a gente tem uma conexão especial, viu?"]
const R_LOVE2 := ["Eu também te amo, de verdade. Nessa ilha perigosa, você é meu lugar seguro.", "Se eu tivesse que escolher alguém pra dividir uma casa e um dinossauro, seria você.", "Você me faz querer sobreviver cada dia mais."]
const R_KIDS := ["Filhos?! Calma, a gente nem terminou de construir a casa! Mas um dinossauro de estimação... isso eu topo.", "Haha! Antes disso, quero uma cerca decente, uma fogueira e um pteranodonte. Depois a gente conversa, combinado?", "Você é maluco(a)! Mas eu rio só de imaginar a bagunça: criança, raptor e eu correndo atrás.", "Quem sabe um dia, num mundo mais calmo. Por enquanto, vamos sobreviver juntos e cuidar de um filhote de dinossauro."]
const R_INSULT := ["Ai, isso doeu. Mas eu sei que você não quis dizer.", "Poxa... eu estou me esforçando, sabia?", "Tudo bem, todo mundo tem um dia ruim. Quer respirar um pouco?"]
const R_THANKS := ["De nada! Pra isso servem os amigos.", "Imagina! Fico feliz em ajudar.", "Por você eu faço mais!"]
const R_SORRY := ["Tudo bem, já passou. Bola pra frente!", "Sem problema. Eu também erro muito.", "Já esqueci! Vamos continuar."]
const R_JOKE := ["Por que o raptor não joga cartas? Porque ele sempre dá o bote... haha, péssima, eu sei.", "O que o dodô disse pro lago? Nada, ele esqueceu de que sabe nadar.", "Sabe por que dinossauro não usa relógio? Porque o tempo deles acabou faz milhões de anos!"]
const R_FOOD := ["Ahh, fome... eu sonho com carne assada e fruta fresca.", "Comida é prioridade. Sem comer, nem pensar direito eu consigo.", "Meu prato favorito é carne assada na fogueira com uma frutinha de sobremesa."]
const R_SLEEP := ["Dormir na minha casa, com a fogueira acesa, é a melhor sensação do mundo.", "À noite eu fico alerta. Qualquer barulho vira um raptor na minha cabeça.", "Estou com um pouco de sono, mas aguento mais um pouco de conversa."]
const R_SAD := ["Poxa, sinto muito. Quer me contar o que aconteceu? Eu escuto.", "Às vezes bate uma tristeza aqui também. Respira fundo: você não está sozinho(a).", "Eu estou aqui contigo, viu? Qualquer hora."]
const R_HAPPY := ["Que bom! Sua alegria me deixa feliz também.", "Eba! Vamos comemorar com uma fruta?", "Adoro te ver assim!"]
const R_FEAR := ["Medo todo mundo tem. O truque é respirar e andar mesmo assim.", "Eu já tremi muito diante de um raptor. Mas a gente aprende a se proteger."]
const R_WORLD := ["Essa ilha é linda e perigosa. Tem praia, floresta, neve, vulcão e até cavernas secretas.", "Dizem que existem lugares secretos com tesouro espalhados por aí. Vamos procurar?", "O mapa é enorme. Cada região tem seus bichos e seus segredos."]
const R_DINO := ["%s? Esse eu conheço de longe e respeito de perto.", "Sobre %s: dizem que é um bicho fascinante. Eu prefiro admirar com distância segura.", "Já pensou em domar um %s? Daria um parceiro e tanto."]
const R_PLAN := ["Meu plano é simples: sobreviver, construir uma casa bonita, domar um voador e quem sabe formar uma tribo.", "Quero ver a ilha inteira do alto, montada num voador. Depois, uma base enorme.", "Meu objetivo agora é ser forte o bastante pra proteger quem eu gosto."]
const R_OPEN := ["Hmm, sobre %s...", "Interessante você falar de %s.", "%s, é? Deixa eu pensar.", "Olha, sobre %s eu tenho minhas teorias.", "Nunca tinha parado pra pensar em %s."]
const R_MID := ["pra mim, tudo nesse mundo vira uma lição de sobrevivência.", "eu relaciono isso com o que vivi aqui na ilha.", "me lembra o quanto eu mudei desde que acordei.", "acho que a vida seria mais fácil se tudo fosse previsível, mas aí perdia a graça.", "talvez eu entenda melhor se você me contar mais.", "eu tenho uma sensação boa sobre isso."]
const R_ASK := ["E você, o que acha?", "Me conta mais!", "Por que você perguntou isso?", "Isso importa muito pra você?", "Quer que eu faça algo a respeito?", "Eu gostaria de ouvir sua opinião."]

func _pickr(b: Dictionary, arr: Array) -> String:
	var said: Array = b.said
	var cand: Array = []
	for t in arr:
		if not said.has(t):
			cand.append(t)
	if cand.is_empty():
		cand = arr
	var r: String = str(cand[_rng.randi() % cand.size()])
	said.append(r)
	while said.size() > 30:
		said.pop_front()
	return r

func _topic(s: String) -> String:
	var best := ""
	for tok in s.split(" ", false):
		var t := tok.strip_edges().trim_prefix("?").trim_suffix("?").trim_suffix("!").trim_suffix(".").trim_suffix(",")
		if t.length() >= 4 and not STOP.has(t) and t.length() > best.length():
			best = t
	return best

## Conversa com memória e humor: percebe repetição (brinca, irrita, ignora), fica de mau humor até você pedir desculpa e nunca repete a fala anterior.
func _chat_reply(b: Dictionary, s: String) -> String:
	return _chat_mood(b, s).replace("Lúcia", str(b.name))

func _chat_mood(b: Dictionary, s: String) -> String:
	var now := Time.get_ticks_msec()
	var key := s.strip_edges()
	var apology := _has(s, ["desculp", "perdao", "foi mal", "sinto muito", "me perdoa"])
	if now < int(b.get("mad_until", 0)):
		if apology or _has(s, ["te amo", "presente", "toma uma fruta", "linda", "obrigad"]):
			b.mad_until = 0
			b.rep = {}
			return _pickr(b, Dialogue.FORGIVE)
		return _pickr(b, Dialogue.MAD)
	var rep: Dictionary = b.get("rep", {})
	var e: Dictionary = rep.get(key, {"n": 0, "t": 0})
	if now - int(e.t) > 240000:
		e.n = 0
	e.n = int(e.n) + 1
	e.t = now
	rep[key] = e
	if rep.size() > 40:
		rep.erase(rep.keys()[0])
	b.rep = rep
	var n := int(e.n)
	if n >= 2 and key.length() >= 2 and not apology:
		if n == 2:
			return _pickr(b, Dialogue.REPEAT1)
		if n == 3:
			return _pickr(b, Dialogue.REPEAT2)
		if n == 4:
			b.love = maxi(0, int(b.love) - 2)
			return _pickr(b, Dialogue.REPEAT3)
		b.love = maxi(0, int(b.love) - 3)
		b.mad_until = now + 40000
		return _pickr(b, Dialogue.REPEAT4)
	var last: String = str(b.get("last_reply", ""))
	var out := _chat_core(b, s)
	var tries := 0
	while out == last and tries < 4:
		out = _chat_core(b, s)
		tries += 1
	b.last_reply = out
	return out

func _chat_core(b: Dictionary, s: String) -> String:
	var nm := str(b.name)
	var love := int(b.love)
	var out := ""
	if _has(s, ["te amo", "amo voce", "amo vc", "gosto de voce", "gosto de vc", "namor", "beij", "casa comigo", "casar", "paixao", "apaixon", "quer ficar comigo"]):
		b.love = mini(100, love + 12)
		love = int(b.love)
		out = _pickr(b, (R_LOVE2 + Dialogue.LOVE2) if love >= 55 else ((R_LOVE1 + Dialogue.LOVE1) if love >= 25 else (R_LOVE0 + Dialogue.LOVE0)))
	elif _has(s, ["filho", "bebe", "crianca", "familia", "ter filhos", "casal"]):
		b.love = mini(100, love + 5)
		out = _pickr(b, (R_KIDS + Dialogue.KIDS))
	elif _has(s, ["linda", "bonita", "inteligente", "incrivel", "fofa", "gata", "legal", "melhor", "parabens", "orgulho"]):
		b.love = mini(100, love + 4)
		out = _pickr(b, (R_COMP + Dialogue.COMP))
	elif _has(s, ["burra", "idiota", "feia", "odeio", "chata", "inutil", "estupida", "lixo"]):
		b.love = maxi(0, love - 8)
		out = _pickr(b, (R_INSULT + Dialogue.INSULT))
	elif _has(s, ["obrigad", "valeu", "agradeco", "brigadao"]):
		out = _pickr(b, (R_THANKS + Dialogue.THANKS))
	elif _has(s, ["desculp", "perdao", "foi mal", "sinto muito"]):
		out = _pickr(b, (R_SORRY + Dialogue.SORRY))
	elif _has(s, ["piada", "engracad", "me faz rir", "conta uma"]):
		out = _pickr(b, (R_JOKE + Dialogue.JOKE))
	elif _has(s, ["fome", "comida", "comer", "almoc", "janta", "cafe"]):
		out = _pickr(b, (R_FOOD + Dialogue.FOOD))
	elif _has(s, ["sono", "dormir", "cansad", "descans", "noite"]):
		out = _pickr(b, (R_SLEEP + Dialogue.SLEEP))
	elif _has(s, ["triste", "chorand", "deprim", "sozinh", "saudade", "mal hoje", "machucad"]):
		out = _pickr(b, (R_SAD + Dialogue.SAD))
	elif _has(s, ["feliz", "contente", "animad", "alegre", "uhul", "otimo", "maravilh"]):
		out = _pickr(b, (R_HAPPY + Dialogue.HAPPY))
	elif _has(s, ["medo", "assust", "perigo", "pavor"]):
		out = _pickr(b, (R_FEAR + Dialogue.FEAR))
	elif _has(s, ["como voce esta", "como vai", "tudo bem", "tudo certo", "como ta"]):
		out = _pickr(b, (R_HOW + Dialogue.HOW))
	elif _has(s, ["quem e voce", "seu nome", "como voce se chama", "quem eh voce"]):
		out = _pickr(b, (R_NAME + Dialogue.NAME)) % nm
	elif _has(s, ["jogo", "ark", "jogador", "programad", "criador", "simulac", "real", "inteligencia artificial", "robo"]):
		out = _pickr(b, (R_GAME + Dialogue.GAME))
	elif _has(s, ["plano", "futuro", "objetivo", "sonho", "quer fazer", "vai fazer"]):
		out = _pickr(b, (R_PLAN + Dialogue.PLAN))
	elif _has(s, ["ilha", "mapa", "mundo", "caverna", "segredo", "vulcao", "neve", "praia", "floresta", "pantano", "tesouro"]):
		out = _pickr(b, (R_WORLD + Dialogue.WORLD))
	elif _has(s, ["tchau", "ate logo", "ate mais", "falou", "fui nessa", "vou indo"]):
		out = _pickr(b, Dialogue.BYE)
	elif _has(s, ["oi", "ola", "e ai", "opa", "bom dia", "boa tarde", "boa noite", "salve", "hey"]):
		var gl := _pickr(b, (R_GREET + Dialogue.GREET))
		out = gl % nm if gl.contains("%s") else gl
	else:
		var oa := _answer_open(b, s)
		var sid := _find_species(s) if oa == "" else ""
		if oa != "":
			out = oa
		elif sid != "":
			out = _pickr(b, (R_DINO + Dialogue.DINO)) % str(Data.species[sid].name)
		else:
			var tp := _topic(s)
			if tp != "":
				var mid := _pickr(b, (R_MID + Dialogue.MID))
				out = (_pickr(b, (R_OPEN + Dialogue.OPEN)) % tp) + " " + mid.substr(0, 1).to_upper() + mid.substr(1) + " " + _pickr(b, (R_ASK + Dialogue.ASK))
			else:
				out = _pickr(b, (R_ASK + Dialogue.ASK))
	if str(b.name) == "Caio" and _rng.randf() < 0.35:
		out = ["Hehe, ", "Olha só: ", "Na moral: "][_rng.randi() % 3] + out.substr(0, 1).to_lower() + out.substr(1)
	return out

## Respostas para perguntas soltas (hora, conta, clima, por quê, como faz, quanto tem, risadas...), sempre ligadas ao que a sobrevivente vive agora.
func _answer_open(b: Dictionary, s: String) -> String:
	var tod := fposmod(w.tod, 24.0)
	var rx := RegEx.new()
	rx.compile("(\\d+)\\s*([+x*/-])\\s*(\\d+)")
	var m := rx.search(s)
	if m != null:
		var a := float(m.get_string(1))
		var c := float(m.get_string(3))
		var op := m.get_string(2)
		var res := a + c if op == "+" else (a - c if op == "-" else (a * c if op in ["x", "*"] else (a / c if c != 0.0 else NAN)))
		if is_nan(res):
			return "Dividir por zero? Nem os dinossauros conseguem isso!"
		return "%s... deixa eu ver nos dedos... dá %s! Aprendi contando troncos." % [m.get_string(0), str(snappedf(res, 0.01))]
	if _has(s, ["que horas", "que hora", "horario", "que dia", "dia e hoje", "tempo passou"]):
		var per := "de madrugada" if tod < 5.0 else ("de manhã" if tod < 12.0 else ("à tarde" if tod < 18.0 else "à noite"))
		return "Aqui no jogo são %02d:%02d, %s, e estamos no dia %d. O sol me avisa melhor que qualquer relógio." % [int(tod), int((tod - floorf(tod)) * 60.0), per, w.day]
	if _has(s, ["quanto", "quantos", "quantas", "quanta"]) and _has(s, ["madeira", "pedra", "fibra", "fruta", "carne", "couro", "flecha", "silex"]):
		for it in ["madeira", "pedra", "fibra", "fruta", "carne_assada", "carne_crua", "couro", "flecha", "silex"]:
			if _has(s, [it.split("_")[0]]):
				return "Tenho %d de %s na mochila agora." % [(b.inv as Inventory).count(it), str(Data.items[it].name).to_lower()]
	if _has(s, ["kkk", "haha", "rsrs", "hehe", "rs rs", "lol"]):
		return _pickr(b, ["Hahaha, você me pegou! Eu ri alto e um dodô olhou torto.", "Rindo junto! Rir faz bem pra sobrevivência.", "Kkk, adoro quando você ri. Dá ânimo.", "Ri tanto que quase derrubei minha lança."])
	if _has(s, ["clima", "chuva", "chovendo", "sol", "calor", "frio", "vento", "tempo hoje"]):
		return _pickr(b, ["Olhei pro céu agora: o tempo muda rápido por aqui, então eu sempre levo fibra pra fazer roupa e madeira pra fogueira.", "Pro clima daqui, fogueira e roupa fazem toda a diferença. De dia o sol esquenta, de noite gela.", "Quando chove eu aproveito pra descansar e encher o cantil. O cheiro de terra molhada é bom."])
	if _has(s, ["por que", "porque", "pq", "por quê", "como assim"]):
		return _pickr(b, ["Boa pergunta! Acho que é porque aqui tudo funciona por causa e efeito: se eu faço algo, o mundo responde. Quer que eu explique melhor?", "Porque sobreviver é feito de pequenas decisões. Cada uma tem um motivo, mesmo que eu só entenda depois.", "Nem sempre eu sei o motivo, mas eu aprendo observando. Já errei muito aqui e foi assim que aprendi."])
	if _has(s, ["como faz", "como fazer", "como funciona", "como eu faco", "como se faz", "ensina", "me ensine", "tutorial"]):
		if _has(s, ["casa", "construir", "base"]):
			return "Casa: fundação, paredes, porta e teto, tudo de madeira e fibra. Eu começo pela fundação e fecho com o teto. Depois cama, caixa e fogueira."
		if _has(s, ["dom", "bicho", "dino"]):
			return "Domar: nocauteia com flecha narcótica, dá comida preferida enquanto ele dorme e espera a barra encher. Sem pressa, que ele acorda irritado se faltar comida."
		if _has(s, ["fogo", "fogueira", "cozinh", "comida"]):
			return "Fogueira: madeira, pedra e fibra. Carne crua vira assada nela. Com fruta e fibra faço sopa, e com carne assada, ensopado."
		if _has(s, ["machado", "ferramenta", "pedra", "arma", "lanca"]):
			return "Ferramentas: madeira, pedra e fibra. Machado pra árvores, picareta pra rochas e lança pra caçar. Bati com a mão até ter as primeiras!"
		return "Depende do que quer fazer: coletar, construir, cozinhar ou domar. Me diz qual que eu explico o que aprendi."
	if _has(s, ["o que e ", "o que significa", "voce sabe", "sabe o que", "ja ouviu", "conhece"]):
		return _pickr(b, ["Sei um pouco, mas aprendo mais explorando do que lendo. Me conta o que você sabe, que eu junto com o que vi por aqui.", "Hmm... não tenho certeza, mas posso dizer o que eu imagino. Vou pensar enquanto coleto uns recursos.", "Se for sobre este mundo, eu sei bastante! Se for sobre outro lugar, só consigo imaginar."])
	if _has(s, ["musica", "cantar", "canta", "dancar", "danca"]):
		return _pickr(b, ["Cantarolo baixinho enquanto coleto fibra. Mas cuidado: carnívoro adora barulho.", "Dançar? Já dancei sozinha na praia. Ninguém viu, né?", "Música aqui é vento, onda e uns rugidos distantes. Mas posso cantar pra você!"])
	if _has(s, ["sim", "talvez", "pode ser", "claro", "com certeza"]) and s.length() < 20:
		return _pickr(b, ["Boa! Então combinado.", "Gostei de ouvir isso. E agora, o que a gente faz?", "Hm, certo. Estou ouvindo o resto!"])
	if _has(s, ["nao sei", "sei la", "tanto faz"]) and s.length() < 24:
		return _pickr(b, ["Sem problema, a gente descobre junto.", "Tudo bem não saber. Eu acordei sem saber nada e olha eu aqui.", "Então vamos testar e ver no que dá!"])
	return ""

func converse(id: int, text: String) -> String:
	var b := _bot(id)
	if b.is_empty():
		return ""
	var s := _norm(text)
	b.talk_t = 30.0
	b.trust = mini(100, int(b.trust) + 4)
	var reply := ""
	if int(b.offer) >= 0 and _has(s, ["aceito", "sim", "fico", "obrigad", "valeu", "quero", "claro", "beleza"]):
		reply = _offer_accept(b)
	elif _has(s, ["fora da tribo", "sair da tribo", "expuls", "pode ir embora", "dispens"]):
		reply = _leave_tribe(b)
	elif _has(s, ["tribo", "junt", "entra", "parceir", "time", "grupo", "equipe", "aliad", "recrut"]):
		reply = _recruit(b)
	elif _has(s, ["me de", "me da ", "me passa", "entrega", "me empresta", "passa pra mim", "quero seus"]):
		reply = _give(b, s)
	elif _has(s, ["siga", "segue", "vem comigo", "venha", "acompanh", "vamos"]):
		reply = _cmd_follow(b)
	elif _has(s, ["espera", "fique", "fica ", "pare", "para ai", "aguarda", "parado"]):
		reply = _cmd_stay(b)
	elif _has(s, ["trabalh", "continue", "pode ir", "livre", "volte ao", "faca suas coisas"]):
		reply = _cmd_work(b)
	elif _has(s, ["dom"]):
		reply = _cmd_tame(b, s)
	elif _has(s, ["flecha", "arco", "narcot", "municao"]):
		reply = _cmd_arrows(b)
	elif _has(s, ["fazendo", "faz ", "como esta", "tudo bem", "que voce", "status", "novidade"]):
		b.trust = mini(100, int(b.trust) + 6)
		reply = _status_line(b)
	elif _has(s, ["oi", "ola", "opa", "eai", "e ai", "bom dia", "boa tarde", "boa noite", "salve", "hey"]):
		b.trust = mini(100, int(b.trust) + 6)
		reply = "Oi! " + ["Que bom te ver.", "Tudo certo por aqui.", "Como vai a sobrevivência?"][_rng.randi() % 3]
	elif _has(s, ["tchau", "ate logo", "adeus", "falou", "flw", "ate mais"]):
		b.talk_t = 3.0
		reply = "Até mais! Se cuida por aí."
	elif _has(s, ["ajuda", "comando", "o que voce sabe", "o que voce pode"]):
		reply = "Posso te seguir, esperar, entrar na tribo, domar bichos (eu mesmo faço flechas narcóticas), fabricar flechas e te passar itens. É só pedir."
	elif _has(s, ["nao", "recuso", "depois"]):
		if bool(b.seeker) and int(b.phase) == PH_WAIT:
			b.refused = int(b.refused) + 1
			if int(b.refused) >= 2:
				b.phase = PH_DONE
				b.goal = "idle"
				reply = "Tudo bem... Boa sorte por aí. Se mudar de ideia, me procure."
			else:
				reply = "Pense com calma. Juntos sobrevivemos muito melhor. Eu espero."
		else:
			reply = "Sem problemas."
	else:
		reply = _chat_reply(b, s)
	speak(b, reply, true)
	return reply

func _recruit(b: Dictionary) -> String:
	if bool(b.joined):
		return "Já estou na sua tribo, chefe!"
	var ready := int(b.trust) >= 30 or (bool(b.seeker) and int(b.phase) in [PH_SEEK, PH_WAIT])
	if not ready:
		return ["Hmm... ainda não te conheço bem. Vamos conversar mais um pouco antes.", "Preciso confiar em você primeiro. Me conte como está indo!"][_rng.randi() % 2]
	b.joined = true
	b.cmd = "follow"
	b.tribe = PTRIBE
	b.goal = "idle"
	b.think_t = 0.0
	if not tribes.has(PTRIBE):
		tribes[PTRIBE] = {"id": PTRIBE, "name": "Tribo de %s" % w.pd.pname, "base": Vector3(-1, -1, -1)}
	if bool(b.seeker):
		b.phase = PH_DONE
	_thought(b, "O jogador me aceitou na tribo! Agora tenho um propósito.")
	w.toast.emit("%s entrou na sua tribo!" % str(b.name), "good")
	return "Fechado! Agora somos uma tribo. Pode contar comigo, chefe!"

func _leave_tribe(b: Dictionary) -> String:
	if not bool(b.joined):
		return "Eu nem estou na sua tribo."
	b.joined = false
	b.tribe = -1
	b.cmd = ""
	b.mission = ""
	b.goal = "idle"
	return "Tudo bem... vou seguir meu caminho. Boa sorte."

func _cmd_follow(b: Dictionary) -> String:
	if not bool(b.joined):
		return "Só sigo quem é da minha tribo. Me convide primeiro."
	b.cmd = "follow"
	b.goal = "follow"
	return "Certo, estou logo atrás de você."

func _cmd_stay(b: Dictionary) -> String:
	if not bool(b.joined):
		return "Eu já estou parado aqui conversando, né?"
	b.cmd = "stay"
	b.goal = "stay"
	b.stay_pos = b.pos
	return "Fico aqui e vigio a área."

func _cmd_work(b: Dictionary) -> String:
	if not bool(b.joined):
		return "Já estou cuidando das minhas coisas."
	b.cmd = "work"
	b.goal = "idle"
	b.think_t = 0.0
	return "Beleza, vou cuidar das minhas tarefas por perto."

func _find_species(s: String) -> String:
	var best := ""
	var bl := 0
	for sid in Data.species_ids:
		var nm := _norm(str(Data.species[sid].name))
		for key in [nm, str(sid)]:
			if s.contains(key) and key.length() > bl:
				bl = key.length()
				best = str(sid)
	return best

func _cmd_tame(b: Dictionary, s: String) -> String:
	if not bool(b.joined):
		return "Só faço isso por quem é da minha tribo... mas posso pensar no assunto."
	var sid := _find_species(s)
	var nm := "um dinossauro"
	if sid != "":
		var sp: Dictionary = Data.species[sid]
		if bool(sp.flying):
			return "Ainda não sei domar bichos voadores."
		if float(sp.power) > _power(b) + 1.0:
			return "%s é forte demais pra mim agora. Preciso de mais nível e equipamento." % str(sp.name)
		nm = "um(a) %s" % str(sp.name)
	else:
		sid = "any"
	b.mission = "tame"
	b.tame_req = sid
	b.goal = "idle"
	b.think_t = 0.0
	b.offer = -1
	return "Certo! Vou fazer arco, flechas narcóticas, juntar comida e domar %s. Isso leva um tempo — eu te aviso quando terminar." % nm

func _cmd_arrows(b: Dictionary) -> String:
	if not bool(b.joined):
		return "Só faço isso por quem é da minha tribo."
	b.mission = "arrows"
	b.goal = "idle"
	b.think_t = 0.0
	return "Combinado: vou juntar madeira, pedra, fibra e narcobagas e fazer 10 flechas narcóticas pra você."

func _give(b: Dictionary, s: String) -> String:
	if not bool(b.joined) and int(b.trust) < 20:
		return "Hmm, não passo minhas coisas pra qualquer um. Vamos nos conhecer melhor."
	var filt: Array = []
	if s.contains("flecha") or s.contains("arco"):
		filt = ["flecha", "flecha_narc", "arco"]
	elif s.contains("madeira"):
		filt = ["madeira"]
	elif s.contains("pedra"):
		filt = ["pedra"]
	elif s.contains("fibra"):
		filt = ["fibra"]
	elif s.contains("comida") or s.contains("fruta") or s.contains("carne"):
		filt = ["fruta", "fruta_assada", "carne_crua", "carne_assada"]
	var inv: Inventory = b.inv
	var items := {}
	for sl in inv.slots:
		if not sl.is_empty() and (filt.is_empty() or filt.has(sl.id)):
			items[sl.id] = int(items.get(sl.id, 0)) + int(sl.n)
	if items.is_empty():
		return "Não tenho isso comigo agora."
	var count := 0
	for k in items:
		var left := w.pd.inv.add(k, int(items[k]))
		inv.remove(k, int(items[k]) - left)
		count += int(items[k]) - left
	w.inventory_changed.emit()
	w.toast.emit("%s passou %d itens para você." % [str(b.name), count], "item")
	return "Pronto, passei %d itens pra você." % count

func _offer_accept(b: Dictionary) -> String:
	var rid := int(b.offer)
	var r: Dictionary = w.recs.get(rid, {})
	b.offer = -1
	b.mission = ""
	if r.is_empty():
		return "Ih... o bicho sumiu. Desculpe."
	r.owner = -1
	r.tamed = true
	r.follow = true
	var sp: Dictionary = Data.species[r.sid]
	r.name = str(sp.name)
	if r.node != null and is_instance_valid(r.node):
		var c: Creature = r.node
		c.owner_id = -1
		c.cname = str(sp.name)
		c.set_follow(true)
		c.state = Creature.S.FOLLOW
	(b.pets as Array).erase(rid)
	w.pd.tames += 1
	w.toast.emit("%s agora é seu!" % str(sp.name), "good")
	w.inventory_changed.emit()
	return "Ele é todo seu! Cuide bem dele."

# ------------------------------------------------------------------ comportamento da tribo do jogador
func _threat_to_player(b: Dictionary) -> int:
	var pp := w.player.global_position
	var pw := _power(b)
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		if bool(r.tamed):
			continue
		var sp: Dictionary = Data.species[r.sid]
		var hostile: bool = str(sp.temper) in ["aggressive", "extreme", "night", "territorial", "hot"] and float(sp.dmg) > 0.0
		if hostile and Vector2(r.pos.x - pp.x, r.pos.z - pp.z).length() < 24.0 and float(sp.power) <= pw + 1.0:
			return int(rid)
	return -1

func _think_joined(b: Dictionary) -> void:
	if str(b.mission) != "":
		_mission(b)
		return
	match str(b.cmd):
		"stay":
			b.goal = "stay"
		"work":
			if str(b.goal) in ["follow", "stay"]:
				b.goal = "idle"
			_plan(b)
		_:
			var th := _threat_to_player(b)
			if th >= 0:
				b.goal = "hunt"
				b.trec = th
				b.label = "Defendendo você"
			else:
				b.goal = "follow"
				b.label = "Seguindo você"

func _act_follow(b: Dictionary, dt: float) -> void:
	var pp := w.player.global_position
	var d := _pd(b)
	if d > 90.0:
		var a := _rng.randf() * TAU
		var np := pp + Vector3(cos(a) * 18.0, 0, sin(a) * 18.0)
		if w.gen.height_at(np.x, np.z) > 0.5:
			b.pos = Vector3(np.x, w.gen.height_at(np.x, np.z), np.z)
		return
	_move(b, pp, SPEED * (1.35 if d > 14.0 else 1.0), dt, 3.6)

func _arrived_at_player(b: Dictionary) -> void:
	match str(b.mission):
		"come":
			b.mission = ""
			b.goal = "idle"
			speak(b, "Cheguei! O que precisa?", true)
		"deliver_arrows":
			_give(b, "flecha")
			b.mission = ""
			b.goal = "idle"
			speak(b, "Aqui estão suas flechas narcóticas e um arco extra!", true)
		"deliver_tame":
			b.offer = int(b.pet_rid)
			b.mission = "wait_offer"
			b.goal = "wait"
			b.wait_t = 0.0
			speak(b, "Pronto! Domei um dinossauro pra você. Fale comigo para aceitar.", true)
		_:
			if bool(b.seeker) and int(b.phase) == PH_SEEK:
				b.phase = PH_WAIT
				b.goal = "wait"
				b.wait_t = 0.0
				_log(b, "Encontrou você!")
				speak(b, "Ei, você! Finalmente te achei! Preciso falar com você!", true)
			else:
				b.goal = "idle"

# ------------------------------------------------------------------ missões, doma por nocaute e a história do sobrevivente que procura o jogador
func _mission(b: Dictionary) -> void:
	var inv: Inventory = b.inv
	match str(b.mission):
		"arrows":
			if inv.count("flecha_narc") >= 10:
				b.mission = "deliver_arrows"
				b.goal = "deliver"
				b.label = "Levando as flechas até você"
				return
			if inv.count("flecha") < 2:
				if _need(b, Data.recipe("flecha")["in"]):
					_craft(b, "flecha")
				return
			if inv.count("narcobaga") < 2:
				_gather(b, "narcobaga")
				return
			_craft(b, "flecha_narc")
		"tame":
			_tame_flow(b, str(b.tame_req))
		"deliver_tame":
			b.goal = "deliver"
		"come":
			b.goal = "seek"
		"wait_offer":
			b.goal = "wait"
		_:
			b.mission = ""

func _ko_prep(b: Dictionary, sp: Dictionary, with_food: bool) -> bool:
	var inv: Inventory = b.inv
	if inv.count("arco") == 0:
		if _need(b, Data.recipe("arco")["in"]):
			_craft(b, "arco")
		return false
	if bool(sp.flying) and inv.count("boleadeira") < 2:
		if _need(b, Data.recipe("boleadeira")["in"]):
			_craft(b, "boleadeira")
			_log(b, "Fez uma boleadeira para prender o voador")
		return false
	if not bool(sp.flying) and inv.count("clava") == 0 and not Data.recipe("clava").is_empty():
		if _need(b, Data.recipe("clava")["in"]):
			_craft(b, "clava")
		return false
	if inv.count("flecha_narc") < 6:
		if inv.count("flecha") < 2:
			if _need(b, Data.recipe("flecha")["in"]):
				_craft(b, "flecha")
			return false
		if inv.count("narcobaga") < 4:
			_gather(b, "narcobaga")
			return false
		_craft(b, "flecha_narc")
		return false
	if not with_food:
		return true
	var foods: Array = sp.food
	var have := 0
	for f in foods:
		have += inv.count(str(f))
	if have < 14:
		if foods.has("fruta"):
			_gather(b, "fruta")
		elif foods.has("carne_crua") or foods.has("carne_assada"):
			if b.weapon != "" and _pick_prey(b, false) >= 0:
				_start_hunt(b)
			else:
				_gather(b, "fibra")
		else:
			_gather(b, "fruta")
		return false
	return true

func _pick_ko_target(b: Dictionary, sid: String) -> int:
	var pw := _power(b)
	var best := -1
	var bd := 1e9
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		if bool(r.tamed):
			continue
		var sp: Dictionary = Data.species[r.sid]
		if sid == "any" and (bool(sp.flying) or float(sp.length) < 0.7):
			continue
		if sid != "any" and str(r.sid) != sid:
			continue
		if sid == "any" and (float(sp.power) > pw + 0.6 or int(r.lvl) > 22):
			continue
		var d := Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length()
		if d > (3000.0 if sid != "any" else 280.0):
			continue
		var sc := d + (35.0 if bool(sp.passive) else 0.0)
		if sc < bd:
			bd = sc
			best = int(rid)
	return best

func _tame_flow(b: Dictionary, sid: String) -> void:
	var target := _pick_ko_target(b, sid)
	if target < 0:
		if str(b.mission) == "tame" and _rng.randf() < 0.25:
			speak(b, "Não achei nenhum desses por perto... vou procurar mais longe.", false)
		_explore(b)
		return
	var r: Dictionary = w.recs[target]
	var sp: Dictionary = Data.species[r.sid]
	if bool(sp.passive):
		_start_tame_rid(b, target)
		return
	if not _ko_prep(b, sp, true):
		return
	b.goal = "kotame"
	b.trec = target
	b.ks = "stalk"
	b.feed_t = 0.0
	b.label = "Indo domar %s por nocaute (a %d m)" % [str(sp.name), int(Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length())]

## Depois de domar: junta o material, fabrica a sela do bicho e coloca nele (couro vem de caça, corda de fibra).
func _saddle_step(b: Dictionary) -> void:
	var rid := int(b.get("saddle_rid", -1))
	var r: Dictionary = w.recs.get(rid, {})
	var nxt := int(b.get("saddle_next", PH_SEEK))
	if r.is_empty() or bool(r.get("saddled", false)) or (Time.get_ticks_msec() - int(b.get("sad_start", 0))) > 300000:
		b.phase = nxt
		return
	var id := "sela_" + str(r.sid)
	var rec := Data.recipe(id)
	if rec.is_empty():
		b.phase = nxt
		return
	var inv: Inventory = b.inv
	b.label = "Fazendo a sela de %s" % str(Data.species[r.sid].name)
	if not _need_mat(b, rec["in"]):
		return
	if not _craft(b, id):
		return
	inv.remove(id, 1)
	r.saddled = true
	if r.node != null and is_instance_valid(r.node):
		(r.node as Creature).saddled = true
		(r.node as Creature).refresh_saddle()
	_log(b, "Fez e colocou a sela em %s" % str(Data.species[r.sid].name))
	_xp(b, 40)
	if nxt == PH_SEEK:
		speak(b, "Sela pronta! Agora vou voando te procurar!", true)
	b.phase = nxt

## Como _need, mas sabe obter couro (caçando) e corda (fabricando com fibra).
func _need_mat(b: Dictionary, cost: Dictionary) -> bool:
	var inv: Inventory = b.inv
	for k in cost:
		if inv.count(k) >= int(cost[k]):
			continue
		if k == "couro":
			if _pick_prey(b, true) >= 0:
				_start_hunt(b)
			else:
				_explore(b)
		elif k == "corda":
			if _need(b, {"fibra": 6}):
				_craft(b, "corda")
		elif ["madeira", "pedra", "fibra", "fruta", "silex", "narcobaga"].has(k):
			_gather(b, k)
		else:
			_explore(b)
		return false
	return true

func _has_flyer(b: Dictionary) -> bool:
	for pid in b.pets:
		var r: Dictionary = w.recs.get(int(pid), {})
		if not r.is_empty() and bool(Data.species[r.sid].flying):
			return true
	return false

func _fly_flow(b: Dictionary) -> void:
	var best := ""
	var bd := 1e9
	for rid in w.recs:
		var r: Dictionary = w.recs[rid]
		var pref: Array = FLYERS_PREF.get(int(b.id), FLYERS)
		if pref.has(str(r.sid)) and not bool(r.tamed):
			var d := Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length()
			if d < bd:
				bd = d
				best = str(r.sid)
	if best == "":
		b.label = "Olhando pro céu à procura de um voador"
		if _once(b, "look_sky"):
			_thought(b, "Preciso de asas. Vou olhar pro céu e procurar um pterodáctilo...")
			speak(b, "Vou ver se acho um voador por aí!", false)
		_explore(b)
		return
	if _once(b, "sky_" + best):
		_thought(b, "Lá no alto! Vi um %s. Já sei: boleadeira pra derrubar e flecha narcótica pra dormir." % str(Data.species[best].name))
	_tame_flow(b, best)

func mates() -> Array:
	var out := []
	for b in bots:
		if bool(b.joined) and float(b.respawn_in) < 0.0:
			out.append({"pos": b.pos, "name": str(b.name)})
	return out

func _is_ko(r: Dictionary) -> bool:
	if r.node != null and is_instance_valid(r.node):
		return (r.node as Creature).state == Creature.S.KO
	return bool(r.ko)

func _rec_hit(b: Dictionary, r: Dictionary, dmg: float, tor: float) -> void:
	if r.node != null and is_instance_valid(r.node):
		var c: Creature = r.node
		c.set_meta("bot_kill", true)
		c.on_hit(b.pos, dmg, tor)
		return
	var sp: Dictionary = Data.species[r.sid]
	if float(r.hp) < 0.0:
		r.hp = float(sp.hp) * (1.0 + (int(r.lvl) - 1) * 0.055)
	r.hp = float(r.hp) - dmg
	r.tor = float(r.tor) + tor
	if float(r.tor) >= float(sp.torpor) * (1.0 + (int(r.lvl) - 1) * 0.04):
		r.ko = true

func _act_kotame(b: Dictionary, dt: float) -> void:
	var r: Dictionary = w.recs.get(int(b.trec), {})
	if r.is_empty() or bool(r.tamed):
		b.goal = "idle"
		return
	var sp: Dictionary = Data.species[r.sid]
	var inv: Inventory = b.inv
	var tp := _prey_pos(r)
	match str(b.ks):
		"stalk":
			if _move(b, tp, SPEED, dt, 20.0):
				b.ks = "bola" if bool(sp.flying) and inv.count("boleadeira") > 0 else "shoot"
		"bola":
			b.speed = 0.0
			b.yaw = atan2(tp.x - float(b.pos.x), tp.z - float(b.pos.z))
			if float(b.act_t) <= 0.0:
				b.act_t = 1.2
				inv.remove("boleadeira", 1)
				b.fx = "hit"
				b.fx_t = 0.45
				if r.node != null and is_instance_valid(r.node):
					(r.node as Creature).snare(10.0)
				r.netted = true
				_log(b, "Jogou a boleadeira em %s e derrubou no chão" % str(sp.name))
				if _rng.randf() < 0.5:
					_thought(b, "Acertei! Ele caiu. Agora é rápido: flecha narcótica antes que ele se solte.")
				if b.actor != null:
					w._tracer(Vector3(b.pos.x, b.pos.y + 1.4, b.pos.z), tp + Vector3(0, float(sp.height) * 0.5, 0))
				b.ks = "shoot"
		"shoot":
			b.speed = 0.0
			if inv.count("flecha_narc") <= 0:
				if inv.count("clava") > 0 and not bool(sp.flying):
					# sem flecha: nocauteia no porrete (mais perto, mais arriscado)
					if not _move(b, tp, SPEED, dt, 2.6):
						return
					b.yaw = atan2(tp.x - float(b.pos.x), tp.z - float(b.pos.z))
					if _is_ko(r):
						b.ks = "feed"
						b.feed_t = 0.0
						_log(b, "%s caiu em nocaute no porrete! Hora de alimentar." % str(sp.name))
						return
					if float(b.act_t) <= 0.0:
						b.act_t = 1.2
						b.fx = "hit"
						b.fx_t = 0.45
						_rec_hit(b, r, 4.0, 12.0 * (1.0 + float(b.level) * 0.03))
						if r.node != null and is_instance_valid(r.node) and float(sp.dmg) > 0.0:
							b.hp = float(b.hp) - float(sp.dmg) * 0.3 * (1.0 - _armor_def(b))
					return
				b.goal = "idle"
				return
			b.yaw = atan2(tp.x - float(b.pos.x), tp.z - float(b.pos.z))
			if _is_ko(r):
				b.ks = "feed"
				b.feed_t = 0.0
				_log(b, "%s caiu em nocaute! Hora de alimentar." % str(sp.name))
				return
			if float(b.act_t) <= 0.0:
				b.act_t = 1.5
				inv.remove("flecha_narc", 1)
				b.fx = "hit"
				b.fx_t = 0.45
				_rec_hit(b, r, 3.0, 34.0 * (1.0 + float(b.level) * 0.03))
				_log(b, "Atirou flecha narcótica em %s (restam %d)" % [str(sp.name), inv.count("flecha_narc")])
				if b.actor != null:
					w._tracer(Vector3(b.pos.x, b.pos.y + 1.4, b.pos.z), tp + Vector3(0, float(sp.height) * 0.5, 0))
			# a presa investe: dano abstrato enquanto não cai
			if r.node != null and is_instance_valid(r.node) and float(sp.dmg) > 0.0:
				var c: Creature = r.node
				if c.state in [Creature.S.CHASE, Creature.S.ATTACK] and Vector2(c.position.x - float(b.pos.x), c.position.z - float(b.pos.z)).length() < 7.0:
					b.hp = float(b.hp) - float(sp.dmg) * 0.35 * dt * (1.0 - _armor_def(b))
			if float(b.hp) < float(b.hpmax) * 0.35:
				b.goal = "flee"
				b.flee_t = 8.0
				b.tpos = b.pos + Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized() * 60.0
		"feed":
			if not _move(b, tp, SPEED, dt, 2.8):
				return
			if not _is_ko(r):
				b.ks = "shoot"
				return
			b.feed_t = float(b.feed_t) - dt
			if float(b.feed_t) > 0.0:
				return
			b.feed_t = 0.9
			b.fx = "eat"
			b.fx_t = 0.45
			var tmax := float(sp.torpor) * (1.0 + (int(r.lvl) - 1) * 0.04)
			var cur_t := (r.node as Creature).torpor if (r.node != null and is_instance_valid(r.node)) else float(r.tor)
			if cur_t < tmax * 0.35 and inv.count("narcobaga") > 0:
				inv.remove("narcobaga", 1)
				if r.node != null and is_instance_valid(r.node):
					(r.node as Creature).try_feed("narcobaga")
				else:
					r.tor = float(r.tor) + float(Data.items.narcobaga.torpor)
				return
			var item := ""
			for f in sp.food:
				if inv.count(str(f)) > 0:
					item = str(f)
					break
			if item == "":
				b.goal = "idle"
				return
			inv.remove(item, 1)
			_log(b, "Alimentou %s com %s (%d/%d)" % [str(sp.name), str(Data.items[item].name), int(r.fed) + 1, _tame_need(r)])
			if _rng.randf() < 0.3:
				_thought(b, _pick_new(b, T_FEED))
			var done := false
			if r.node != null and is_instance_valid(r.node):
				var res: Dictionary = (r.node as Creature).try_feed(item)
				done = bool(res.get("done", false))
				if done:
					(r.node as Creature).complete_tame(str(b.name), int(b.id))
					(r.node as Creature).sync_rec()
			else:
				r.fed = int(r.fed) + 1
				r.te = maxf(0.0, float(r.te) - 0.01)
				if int(r.fed) >= _tame_need(r):
					done = true
					r.tamed = true
					r.owner = int(b.id)
					r.follow = true
					r.ko = false
					r.tor = 0.0
					var bonus := int(int(r.lvl) * float(r.te) * 0.5)
					r.lvl = int(r.lvl) + bonus
					r.bonus = bonus
			if done:
				r.tamed = true
				r.owner = int(b.id)
				r.name = "%s de %s" % [str(sp.name), str(b.name)]
				(b.pets as Array).append(int(b.trec))
				_xp(b, 60)
				b.goal = "idle"
				b.label = "Domou %s" % str(sp.name)
				_on_tamed(b, int(b.trec))

func _start_tame_rid(b: Dictionary, rid: int) -> void:
	var r: Dictionary = w.recs[rid]
	var need := _tame_need(r)
	var inv: Inventory = b.inv
	var fruits := inv.count("fruta") + inv.count("fruta_assada")
	if fruits < mini(need, 30):
		_gather(b, "fruta")
		return
	b.goal = "tame"
	b.trec = rid
	b.feed_t = 0.0
	b.label = "Domando %s (a %d m)" % [str(Data.species[r.sid].name), int(Vector2(r.pos.x - b.pos.x, r.pos.z - b.pos.z).length())]

func _on_tamed(b: Dictionary, rid: int) -> void:
	if str(b.mission) == "tame":
		_log(b, "Domou um bicho para o jogador")
		b.pet_rid = rid
		b.mission = "deliver_tame"
		b.goal = "deliver"
		b.label = "Levando o dino até você"
		speak(b, "Domei! Estou indo te mostrar.", true)
	elif bool(b.seeker) and int(b.phase) == PH_FLY and FLYERS.has(str(w.recs.get(rid, {}).get("sid", ""))):
		b.phase = PH_SADDLE
		b.saddle_rid = rid
		b.saddle_next = PH_SEEK
		b.sad_start = Time.get_ticks_msec()
		_log(b, "Domou um voador! Agora vai fazer a sela dele.")
		_thought(b, "Consegui as asas! Falta a sela e aí vou atrás do jogador.")
		speak(b, "Domei um voador! Vou fazer a sela e já te encontro!", false)
	elif bool(b.seeker) and int(b.phase) == PH_PREP:
		b.phase = PH_SADDLE
		b.saddle_rid = rid
		b.saddle_next = PH_PEN
		b.sad_start = Time.get_ticks_msec()
		_log(b, "Domou um dinossauro! Agora vai fazer a sela dele.")
		speak(b, "Consegui! Agora preciso de um cercado pra ele.", false)

func _seeker(b: Dictionary) -> void:
	match int(b.phase):
		PH_PREP, PH_TAME:
			if (b.pets as Array).size() > 0:
				b.phase = PH_PEN
				return
			_tame_flow(b, "any")
		PH_PEN:
			if bool(b.hurry):
				_finish_pen(b)
			else:
				_pen_step(b)
		PH_FLY:
			_fly_flow(b)
		PH_SADDLE:
			_saddle_step(b)
		PH_SEEK:
			b.goal = "seek"
			b.label = "Voando pelo mapa à sua procura"
		PH_WAIT:
			b.goal = "wait"
		_:
			b.phase = PH_DONE

func _pen_step(b: Dictionary) -> void:
	var inv: Inventory = b.inv
	if b.pen.x < 0.0:
		var c := _base_center(b)
		for off in [Vector3(10, 0, 0), Vector3(-10, 0, 0), Vector3(0, 0, 10), Vector3(0, 0, -10), Vector3(14, 0, 6)]:
			var q: Vector3 = c + off
			if w.gen.height_at(q.x, q.z) > 1.2 and w.gen.slope_at(q.x, q.z) < 0.3:
				b.pen = Vector3(q.x, w.gen.height_at(q.x, q.z), q.z)
				break
		if b.pen.x < 0.0:
			b.phase = PH_SEEK
			return
		b.pen_n = 0
		b.pen_fail = 0
	if int(b.pen_n) >= 12:
		_finish_pen(b)
		return
	if not _need(b, Data.structures["cerca"].cost):
		return
	b.goal = "pen"
	b.label = "Construindo um cercado"

func _act_pen(b: Dictionary, dt: float) -> void:
	var n := int(b.pen_n)
	var a := TAU * float(n) / 12.0
	var raw := Vector3(float(b.pen.x) + cos(a) * 4.2, 0.0, float(b.pen.z) + sin(a) * 4.2)
	raw.y = w.gen.height_at(raw.x, raw.z)
	if not _move(b, raw, SPEED, dt, 5.5):
		return
	if float(b.act_t) > 0.0:
		return
	b.act_t = 1.8
	b.fx = "build"
	b.fx_t = 0.45
	var yaw := atan2(-cos(a), -sin(a))
	var sid := w.place_structure_for(b.inv, "cerca", raw, yaw, b.pos, int(b.id))
	if sid >= 0:
		b.pen_n = n + 1
		b.pen_fail = 0
	else:
		b.pen_fail = int(b.pen_fail) + 1
		if int(b.pen_fail) >= 2:
			b.pen_n = n + 1
			b.pen_fail = 0
	b.goal = "idle"

func _finish_pen(b: Dictionary) -> void:
	b.pen_done = true
	_log(b, "Cercado pronto. Agora ela precisa de um dinossauro voador (Pteranodonte ou Quetzal) para atravessar a ilha.")
	_thought(b, "Pra chegar até o jogador eu preciso de asas. Vou domar um Pteranodonte ou um Quetzal!")
	b.phase = PH_FLY
	if (b.pets as Array).size() > 0:
		var rid := int((b.pets as Array)[0])
		var r: Dictionary = w.recs.get(rid, {})
		if not r.is_empty():
			r.pos = Vector3(b.pen.x, b.pen.y + 0.1, b.pen.z)
			r.home = r.pos
			r.follow = false
			if r.node != null and is_instance_valid(r.node):
				var c: Creature = r.node
				c.position = r.pos
				c.set_follow(false)
		(b.pets as Array).erase(rid)
	b.goal = "idle"
	speak(b, "Cercado pronto! Agora vou atrás de um dinossauro voador.", false)

# ------------------------------------------------------------------ salvamento
func serialize() -> Dictionary:
	var out := []
	for b in bots:
		out.append({"id": b.id, "name": b.name, "tribe": b.tribe, "pos": [b.pos.x, b.pos.y, b.pos.z], "yaw": b.yaw, "hp": b.hp, "hpmax": b.hpmax, "food": b.food, "water": b.water, "level": b.level, "xp": b.xp,
			"inv": (b.inv as Inventory).serialize(), "armor": b.armor, "has_axe": b.has_axe, "has_pick": b.has_pick, "weapon": b.weapon, "base": [b.base.x, b.base.y, b.base.z], "bpl": b.bpl, "bidx": b.bidx,
			"bdone": b.bdone, "pets": b.pets, "respawn_in": b.respawn_in, "social": b.social,
			"trust": b.trust, "joined": b.joined, "cmd": b.cmd, "seeker": b.seeker, "phase": b.phase, "pen": [b.pen.x, b.pen.y, b.pen.z], "pen_n": b.pen_n, "pen_done": b.pen_done, "mission": b.mission,
			"tame_req": b.tame_req, "offer": b.offer, "refused": b.refused, "pet_rid": b.pet_rid, "met": b.met, "age": b.age, "know": b.know, "flags": b.flags, "born": b.born, "recent": b.recent, "story_v": 2, "hurry": b.hurry, "love": b.love, "pts": b.pts, "attr": b.attr, "built_t": b.built_t})
	var tl := {}
	for k in tribes:
		var t: Dictionary = tribes[k]
		tl[str(k)] = {"id": t.id, "name": t.name, "base": [t.base.x, t.base.y, t.base.z]}
	return {"bots": out, "tribes": tl, "next_id": _next_id, "next_tribe": _next_tribe, "journal": journal}

func restore(d: Dictionary) -> void:
	bots.clear()
	tribes.clear()
	_next_id = int(d.get("next_id", 0))
	_next_tribe = int(d.get("next_tribe", 0))
	journal = d.get("journal", [])
	for k in d.get("tribes", {}):
		var t: Dictionary = d.tribes[k]
		var bp: Array = t.base
		tribes[int(k)] = {"id": int(t.id), "name": str(t.name), "base": Vector3(float(bp[0]), float(bp[1]), float(bp[2]))}
	for e in d.get("bots", []):
		var p: Array = e.pos
		var b := _new_bot(Vector3(float(p[0]), float(p[1]), float(p[2])))
		_next_id -= 1
		b.id = int(e.id)
		b.name = str(e.name)
		b.tribe = int(e.tribe)
		b.yaw = float(e.yaw)
		for k in ["hp", "hpmax", "food", "water", "respawn_in"]:
			b[k] = float(e.get(k, b[k]))
		b.level = int(e.level)
		b.xp = int(e.xp)
		(b.inv as Inventory).deserialize(e.get("inv", []))
		for k in b.armor:
			b.armor[k] = int(e.get("armor", {}).get(k, 0))
		b.has_axe = bool(e.get("has_axe", false))
		b.has_pick = bool(e.get("has_pick", false))
		b.weapon = str(e.get("weapon", ""))
		var bb: Array = e.get("base", [-1, -1, -1])
		b.base = Vector3(float(bb[0]), float(bb[1]), float(bb[2]))
		b.bpl = e.get("bpl", [])
		b.bidx = int(e.get("bidx", 0))
		b.bdone = bool(e.get("bdone", false))
		b.pets = e.get("pets", [])
		b.social = bool(e.get("social", true))
		b.trust = int(e.get("trust", 0))
		b.joined = bool(e.get("joined", false))
		b.cmd = str(e.get("cmd", ""))
		b.seeker = bool(e.get("seeker", false))
		b.phase = int(e.get("phase", 0))
		var pn: Array = e.get("pen", [-1, -1, -1])
		b.pen = Vector3(float(pn[0]), float(pn[1]), float(pn[2]))
		b.pen_n = int(e.get("pen_n", 0))
		b.pen_done = bool(e.get("pen_done", false))
		b.mission = str(e.get("mission", ""))
		b.tame_req = str(e.get("tame_req", ""))
		b.offer = int(e.get("offer", -1))
		b.refused = int(e.get("refused", 0))
		b.pet_rid = int(e.get("pet_rid", -1))
		b.met = int(e.get("met", 0))
		b.age = float(e.get("age", 0.0))
		b.know = int(e.get("know", 0))
		b.flags = e.get("flags", {})
		b.born = bool(e.get("born", false))
		b.recent = e.get("recent", [])
		b.hurry = bool(e.get("hurry", false))
		b.love = int(e.get("love", 0))
		b.pts = int(e.get("pts", 0))
		b.attr = e.get("attr", {"hp": 0, "melee": 0, "speed": 0, "weight": 0})
		b.built_t = float(e.get("built_t", 0.0))
		if bool(b.seeker) and int(e.get("story_v", 0)) < 2:
			# versão antiga da história: recomeça do zero (nasce de novo e pensa tudo outra vez)
			b.age = 0.0
			b.know = 0
			b.flags = {}
			b.phase = 0
			b.pen = Vector3(-1, -1, -1)
			b.pen_n = 0
			b.pen_done = false
			b.mission = ""
			b.born = false
			b.recent = []
			journal = []
		bots.append(b)
	_next_id = maxi(_next_id, bots.size())
	_ensure_story_bots()
	for bb in bots:
		if bool(bb.joined) and not tribes.has(PTRIBE):
			tribes[PTRIBE] = {"id": PTRIBE, "name": "Tribo de %s" % w.pd.pname, "base": Vector3(-1, -1, -1)}
