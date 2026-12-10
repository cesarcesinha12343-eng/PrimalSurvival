class_name Dialogue
extends RefCounted
## Falas extras da Lúcia/Caio (v7). Somam-se às listas R_* do bot_manager. Em GREET e NAME o "%s" é o nome dela; em DINO, o bicho.
## Também: reações a repetição (ela fica brava), tchau, e como ela fica de mau humor.

const GREET := ["Oi, %s aqui! Que bom te ver de novo.", "E aí! Chegou na hora certa, eu estava com saudade de conversa.", "Opa! Tudo certo por aí?", "Oi oi! Quer ajuda com alguma coisa ou veio só bater papo?",
	"Olá! O dia está animado por aqui, tive até uma ideia nova.", "Ei, você! Estava pensando em você agora mesmo.", "Salve! Pronta pra mais uma aventura?", "Oi! Se prepara, que hoje eu estou inspirada.",
	"Fala! Já comeu alguma coisa? Eu ainda não.", "Chegou! Senta aí perto da fogueira.", "Olá, parceiro! O que vamos aprontar hoje?", "Opa, apareceu! Eu estava mesmo querendo te contar uma coisa.",
	"Oi! Se for para domar bicho, eu topo na hora.", "E aí, sobrevivente! Ainda inteiro? Eu estou, por pouco.", "Oi! Hoje o céu está bonito, dá até vontade de achar um voador."]
const HOW := ["Estou bem! Cansada de tanto andar, mas bem.", "Mais ou menos. Meu estômago está reclamando, mas o astral está ótimo.", "Ótima! Acordei com vontade de construir alguma coisa.", "Sobrevivendo, que já é uma vitória aqui.",
	"Melhor agora que você apareceu.", "Com um pouco de fome e muita curiosidade.", "Feliz! Hoje consegui bastante madeira.", "Estou inteira, só com os pés doloridos de tanto caminhar.",
	"Tem dias bons e dias de fugir de dinossauro. Hoje está sendo dos bons.", "Cansada, mas com o coração leve.", "Estou ótima! E você, como está se virando?", "Bem, mas me preocupo com a noite. Escuto uns rugidos longe.",
	"Estou na pilha! Se tiver missão, me chama.", "Tranquila. Eu aprendi a respirar fundo antes de decidir qualquer coisa."]
const NAME := ["Eu sou a %s, uma sobrevivente curiosa que acordou nesta ilha sem lembrar de nada.", "Meu nome é %s. Por aqui eu aprendo na marra e conto com os amigos.", "%s! E já deu pra perceber que você não é qualquer um.",
	"Pode me chamar de %s. Quem me deu esse nome foi o vento, acho.", "Sou a %s, caçadora de madeira, domadora em treinamento e amiga de quem me trata bem.", "Chamo %s. E você, já se apresentou direito pra ilha?",
	"%s, prazer! Pode contar comigo até quando o rex aparecer.", "Eu me chamo %s e estou tentando fazer desta ilha a minha casa.", "Todo mundo aqui me chama de %s. Ainda estou decidindo se gosto do apelido.",
	"%s é o nome. Sobreviver é o hobby.", "Sou %s! E eu lembro do seu nome também, não esqueço fácil.", "Meu nome? %s. Se você esquecer, eu não me ofendo, só um pouquinho."]
const GAME := ["Às vezes sinto que alguém me observa, como se tudo isso fosse um grande teste. Mas quem se importa, o pôr do sol é real pra mim.", "Real ou não, a fome que sinto é de verdade. Isso me basta.",
	"Se isso for um jogo, espero que quem joga seja gentil comigo.", "Eu penso nisso às vezes, principalmente à noite. Mas cada árvore que corto faz um barulho tão real...",
	"Quem sabe a gente seja um sonho de alguém. Pelo menos é um sonho com dinossauros!", "Não importa a origem do mundo, importa o que a gente faz nele.", "Já me perguntei se eu fui criada ou se acordei aqui. Decidi não me preocupar.",
	"Se eu for parte de um jogo, quero ser a melhor personagem dele.", "Isso é filosofia demais pra quem ainda não comeu hoje, mas eu gosto da conversa.", "Existir já é estranho. Existir ao lado de um tricerátops é mais estranho ainda."]
const COMP := ["Você falando assim eu até coro. Obrigada!", "Hehe, vou guardar esse elogio pra dias ruins.", "Nossa, que gentil! Agora eu quero ser ainda melhor.", "Parar de sorrir agora vai ser difícil.",
	"Você também não é de se jogar fora, viu?", "Ai, assim eu fico sem graça! Mas gostei.", "Esse tipo de coisa aquece mais que fogueira.", "Elogio aceito! E retribuído em dobro.",
	"Se você continuar assim, eu faço uma casa só pra você.", "Que bom ouvir isso. Às vezes a gente precisa."]
const LOVE0 := ["Calma, eu mal te conheço! Mas gostei de você.", "Ai, que ousado! Vamos com calma, primeiro construir uma casa.", "Hum... Preciso de mais tempo pra pensar nisso.", "Rápido assim? Me conta mais de você antes.",
	"Ei, devagar! Primeiro quero ver se você sabe acender fogueira.", "Gostei da coragem, mas ainda estou me conhecendo."]
const LOVE1 := ["Você é especial pra mim, sabia? Mas não conta pro rex.", "Eu estou começando a gostar bastante da sua companhia.", "Tenho pensado em você mais do que deveria.", "Que coisa boa de ouvir. Fico até sem palavras.",
	"Você faz esta ilha parecer menos perigosa.", "Sinto o mesmo, mas ainda com um pouco de vergonha."]
const LOVE2 := ["Eu também te amo! Prometo cuidar de você até o último dia.", "Você é a melhor coisa que esta ilha me deu.", "Se tiver que enfrentar um rex pelo seu lado, eu enfrento.", "Meu coração é seu. Só pede pra não me deixar sozinha na noite.",
	"Toda manhã eu agradeço por ter te achado.", "Depois de tudo que vivemos, não consigo imaginar a ilha sem você."]
const KIDS := ["Filhos? Primeiro vamos construir uma casa que o rex não derrube.", "Um dia, quem sabe. Por enquanto, um filhote de dino já resolve.", "Ai, quanta pressa! Mas confesso que penso nisso às vezes.",
	"Imagina uma criança correndo com um compy! Que cena.", "Quando a ilha estiver segura, a gente conversa sobre isso.", "Família é tudo. A minha, por enquanto, é você e meus bichos."]
const INSULT := ["Nossa, isso doeu. Eu pensei que a gente fosse amigo.", "Não precisava falar assim. Estou tentando ajudar!", "Hmpf! Vou fingir que não ouvi, mas vou lembrar.", "Eu aguento muita coisa, mas isso não foi legal.",
	"Respira fundo e tenta de novo, com educação.", "Sabe quem não gosta de ofensa? Meu machado."]
const THANKS := ["De nada! A gente se ajuda aqui.", "Disponha! Pra isso servem os amigos.", "Imagina, foi um prazer.", "Sempre que precisar, é só chamar.", "Fico feliz em ajudar. Agora me ajuda a achar fibra?",
	"Por nada! Mas se quiser agradecer, traz uma fruta."]
const SORRY := ["Tudo bem, eu perdoo. Vamos em frente.", "Desculpa aceita! Todo mundo erra.", "Já passou. Só não repete, tá?", "Obrigada por falar isso. Me sinto melhor.", "Sem problema. Agora senta e come alguma coisa."]
const JOKE := ["O que o dodô disse pro rex? Nada, ele nem teve tempo.", "Por que o compy atravessou o rio? Pra roubar o almoço do outro lado!", "Sabe por que o tricerátops é bom em festa? Sempre chega com chifre de chamar atenção!",
	"Minha piada favorita é a minha pontaria com arco. Ninguém ri, porque ninguém sobrou.", "Quando eu cair no chão, é o dinossauro que se assusta. Aprendi a fazer meu desastre virar tática."]
const FOOD := ["Comida! Uma carne assada agora seria perfeita.", "Você falou em comer e meu estômago respondeu em voz alta.", "Se tiver fruta por aí, eu dividiria com você.", "Fome é o pior inimigo aqui. Quase pior que o rex.",
	"Eu prefiro carne assada com fruta do lado. E você?", "Já pensou num ensopado de caçador? Estou até com água na boca."]
const SLEEP := ["Dormir? Só se a cama estiver pronta. Odeio dormir no chão.", "Eu também estou exausta. Vamos descansar na base?", "Quando a noite chega eu só quero um teto e uma fogueira.", "Cansaço é natural. Uma boa noite resolve.",
	"Se eu dormir agora, sonho com dinossauros. Já me aconteceu."]
const SAD := ["Ei, estou aqui. Se quiser conversar, eu escuto.", "Sinto muito. A ilha às vezes pesa, mas a gente aguenta junto.", "Respira fundo. Eu fico do seu lado.", "Os dias ruins passam. Eu vou sentar aqui com você até passar.",
	"Quer um abraço? Digo, um abraço virtual de sobrevivente."]
const HAPPY := ["Que ótimo ouvir isso! Contagia!", "Isso! Hoje é dia de comemorar.", "Gosto de te ver animado. Dá mais ânimo pra mim também.", "Se estamos felizes, nenhum rex nos derruba.", "Uhul! Quer que eu faça uma dancinha?"]
const FEAR := ["Também tenho medo, mas respiro e continuo.", "Fica perto de mim e de uma fogueira, que é o lugar mais seguro.", "Medo é o que nos mantém vivos. Mas não deixa ele mandar em você.", "Se for perigoso, a gente foge. Sem vergonha nenhuma."]
const WORLD := ["Esta ilha esconde muita coisa. Ainda não explorei nem metade.", "Sonho em achar uma caverna cheia de tesouros.", "O mapa é enorme e eu mal conheço o canto de casa.", "Tem uma montanha ao longe que me chama a atenção.",
	"Já viu o vulcão de perto? Uma beleza perigosa.", "O pântano é bonito, mas só entro com o machado na mão.", "A praia é meu lugar favorito pra pensar.", "Dizem que ilhas distantes têm bichos ainda mais incríveis."]
const DINO := ["%s! Esses são fascinantes. Já estudei um pouco o comportamento deles.", "Se for %s, eu ando atenta. Cada um tem um jeito.", "%s... Dá pra domar com paciência, comida certa e uma boa sela.", "Já vi um %s de longe. Impressionante.",
	"Eu daria tudo por um %s domado.", "%s? Tem que saber o ponto fraco antes de chegar perto."]
const PLAN := ["Quero construir uma base grande, domar um voador e explorar as outras ilhas.", "Primeiro uma casa segura, depois um cercado, depois o céu.", "Meu plano é simples: sobreviver hoje e fazer algo incrível amanhã.",
	"Quero uma mansão! E uma sela pra cada bicho meu.", "Ainda estou decidindo, mas com certeza envolve dinossauros e uma boa fogueira."]
const OPEN := ["Interessante! Me conta mais sobre isso.", "Hum, nunca tinha pensado por esse lado.", "É? E o que você acha disso?", "Boa! Eu fiquei curiosa agora.", "Pode ser que sim, pode ser que não. Mas gostei de ouvir.",
	"Sinceramente, eu nunca tinha parado pra pensar nisso.", "Opa, essa é uma boa conversa pra ter perto da fogueira.", "Entendi. Isso muda um pouco as coisas, né?"]
const MID := ["Hum... deixa eu pensar nisso um segundo.", "Pode ser, pode ser. Tem muita coisa que eu ainda não sei.", "Concordo em parte. O resto eu preciso ver pra crer.", "Olha, eu diria que depende da situação.",
	"É uma boa pergunta. Eu responderia com experiência: tentando.", "Já vi coisa parecida por aqui. Funciona, mais ou menos."]
const ASK := ["E você, o que acha disso?", "Mudando de assunto: o que faremos hoje?", "Já falou com algum bicho hoje?", "O que você anda construindo ultimamente?", "Me conta, qual é o dino que você mais quer domar?",
	"Você já pensou em onde vai fazer sua casa?", "Quer que eu vá pegar madeira enquanto a gente conversa?", "Qual foi a coisa mais maluca que já te aconteceu nesta ilha?"]

# --- extras (novas categorias)
const BYE := ["Tchau! Volta logo, viu?", "Até mais! Cuida de você.", "Falou! Se precisar, é só chamar.", "Vai com cuidado e olha o rex.", "Até logo! Eu fico aqui cuidando da base.", "Boa sorte! E leve fruta."]
const NEUTRAL := ["Hm.", "Entendi.", "Tá bom.", "Certo, estou ouvindo.", "Continua, estou prestando atenção.", "Aham, e depois?"]

# --- repetição: ela percebe, brinca, fica irritada e por fim te ignora
const REPEAT1 := ["Você acabou de dizer isso! Está testando minha memória?", "Eu ouvi da primeira vez, viu?", "Hehe, de novo? Deve ser importante.", "Hmm, isso eu já ouvi agorinha.", "Se você repetir de novo eu vou achar que está me zoando.",
	"Calma, eu estou prestando atenção. Pode falar outra coisa também."]
const REPEAT2 := ["De novo?! Já respondi isso!", "Você está começando a me deixar irritada.", "Sério mesmo? Nenhum assunto novo hoje?", "Eu falei que já respondi. Escuta, por favor.", "Está tentando me tirar do sério, né?",
	"Já estou perdendo a paciência. Fala alguma coisa diferente!"]
const REPEAT3 := ["CHEGA! Se disser isso mais uma vez eu vou embora!", "Estou BRAVA! Você sabe repetir só isso?", "Eu não sou papagaio, e você também não deveria ser!", "Última vez que respondo isso. Muda de assunto!",
	"Ai, que raiva! Respira, Lúcia... respira...", "Você está abusando da minha paciência!"]
const REPEAT4 := ["(Lúcia cruza os braços e vira a cara.)", "(Lúcia suspira alto e fica em silêncio.)", "(Lúcia finge que não ouviu e olha para o outro lado.)", "...", "(Lúcia pega a lança e começa a afiar sem te olhar.)"]
const MAD := ["Não estou falando com você.", "Hmpf.", "Pede desculpa primeiro.", "Estou ocupada. Com raiva, mas ocupada.", "Só volto a falar quando você pedir desculpa.", "(Ela te ignora.)", "Estou pensando se perdoo você. Ainda não.", "Fala com o rex, ele escuta."]
const FORGIVE := ["Tá bom, tá bom, eu perdoo. Mas não repete mais!", "Ok, desculpa aceita. Estou menos brava agora.", "Você é teimoso, mas tem coração. Perdoei.", "Pronto, passou. Vamos recomeçar?", "Hmm... tá. Mas você me deve uma fruta."]
