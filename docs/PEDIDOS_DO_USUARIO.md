# TUDO QUE O USUÁRIO JÁ PEDIU (registro completo, em ordem)

Este arquivo existe para que NENHUMA IA esqueça um pedido. Foi montado lendo a conversa inteira do usuário com o Claude principal (e depois com o Claude que montou o GitHub). As frases entre aspas são do usuário, quase como ele escreveu.

Legenda: ✅ feito (segundo o README) | ⚠️ feito mas o usuário NÃO confirmou no celular | ❌ falta ou ficou ruim

---

## Quem é o usuário
- Joga **no celular (Android)**, não no PC. "EU JOGO NO MOBILE E NÃO NO PC".
- Contas grátis do Claude. O limite acaba toda hora. Quer terminar o jogo até a próxima semana.
- Quer respostas curtas, "sem enrolação", "sem testes", e ver o resultado logo.
- Não é programador. Explique simples.
- Quer arquivos que ele só precise "implementar". Não quer foto/imagem gerada de especificação: quer o arquivo e o jogo funcionando.

## Pedidos sobre o chão, mapa e mundo
1. "Tira o chão block e faz o chão que nem Fortnite, montanhas igual Fortnite." — ✅ chão suave feito na v0.6 (continua precisando ficar mais bonito, com texturas)
2. "Otimiza pra caramba / o jogo bonito e otimizado." — ⚠️ resolução automática (v1.4), física 60 Hz; nunca medido no celular
3. "Mal otimizado, bem mal otimizado, corrige isso e otimiza muito." — ❌ continua sendo prioridade
4. "O mapa igual ao ARK, incluindo cavernas e lugares secretos." — ❌ só entraram salas de caverna e 10 segredos. O mapa NÃO é parecido com o ARK
5. "Pesquise fotos de todos os cantos do ARK e faça." — ❌ as 130 fotos estão em docs/referencias, ninguém fez o mapa a partir delas
6. "Tô conseguindo ver por dentro de pedras, folhas, arbustos e árvores." — ⚠️ corrigido na v1.0, não confirmado
7. "Quando ando e passo numa parte levemente inclinada eu sou teleportado pra cima (mini TP)." — ✅ corrigido na v0.8
8. "Fibra vem do mato, não da árvore." — ✅ v0.8
9. "Por que dá pra pegar pedra com a mão?" (pedra grande exige machado/picareta) — ✅ v0.6
10. "Os dinos não vêm pra água." — ✅ v0.6
11. Colocar as texturas ambientCG 1K no jogo "sem bugs, sem acabar o limite e rapidinho". — ❌ estão em assets/textures mas NÃO foram aplicadas
12. Quer lugares do ARK: cachoeiras, vulcão, lava, neve, castelos, torres, cavernas de cristal/gelo/lava/bioluminescentes (veja as fotos). — ❌

## Pedidos sobre controles, HUD e mochila
13. "Só o botão da mochila e o Chat existem; Mapa é um ITEM, não um botão; Craft e Configurações ficam DENTRO da mochila." — ✅ v0.6
14. Analógico: "o anel fica parado e só a bolinha mexe; empurrar a bolinha até o topo faz correr". — ✅ v0.6.1 (não confirmado)
15. "Não dá pra personalizar o HUD." — ⚠️ v1.0: Mochila > Configurações > Personalizar HUD
16. "Não dá pra trocar os itens de lugar, tipo pôr o machado no slot 1." — ⚠️ v1.0: arrastar ou botão "Mover para outro slot"
17. "Recolher estrutura: eu pego no botão usar e ele sumiu." — ✅ v0.8 (segurar 2s devolve o item)
18. Botão de Câmera 1ª/3ª pessoa. — ✅
19. **ESQUECIDO:** feedback ao bater na árvore/pedra/arbusto, igual ao ARK (foto 45 do PDF): aviso na tela "+9 Madeira" / "ADDED: 9x Flint" à esquerda, números verdes flutuando no ponto da batida, lascas/folhas/poeira, árvore balançando e sumindo quando acaba, e o mesmo para bater em dinos (número de dano). — ❌ NÃO existe. Está na tarefa G.
20. Mais feedback "e etc" estilo ARK: barras de vida/comida/água/estamina, ícones de status, aviso de level up ("LEVEL-UP IS AVAILABLE", fotos 69 e 71), bússola/coordenadas (fotos 42, 87), barra de atalhos. — ❌ conferir o que já existe

## Pedidos sobre craftings, itens e jogabilidade
21. "Faltam muitos craftings." — ❌ hoje 32 itens e 24 receitas. Adicionar muito mais
22. Arco, flechas, cerca, ícones reais dos itens (não quadrados marrons, não SVG feio). — ✅ ícones realistas na v1.5 (conferir)
23. "Ferramentas na mão do jeito errado / segurando errado." — ⚠️ v0.9 e v1.2 mexeram (lâmina para frente, arco na esquerda); conferir
24. "A tocha acende luz." — ✅ v0.9
25. Doma de verdade (arco, flecha narcótica, comida, tempo). — ✅
26. Nadar com animação. — ❌ conferir
27. Argentavis ("cadê o Argentavis?"). — ✅ v0.9
28. "Mapa só mostra quem é da minha tribo." — ✅ v0.8

## Pedidos sobre dinossauros
29. "Os dinos estão muito feios, sem animação de atacar, a IA deles é burra, para do nada." — ⚠️ v1.0 deu um ataque (bote e mordida) e desvio de obstáculos; ainda feio
30. "Quero dinos menos block, mais Fortnite / sem blocky." — ⚠️ v1.2 suavizou; v1.3 olhos; v1.5 refez os voadores. Ainda feios
31. "Os dinossauros estão horríveis, principalmente os voadores. Tire print de cada dinossauro, pesquise no ARK e compare para deixar IGUAL." — ❌ nunca foi feito
32. "Quero todos os dinos do ARK que faltam." — ❌ são 48 espécies (lista em docs/ESPECIES.md)
33. "Animações mais completas." — ❌

## Pedidos sobre o personagem do jogador
34. "Personagem igual ao do Fortnite." — ❌ nunca foi atendido com modelo de verdade
35. "Meu personagem está parecendo uma menina." — ✅ virou masculino na v0.7 (cabelo curto, barba, ombros largos)
36. "Só vi você mexer o braço, quero animações MAIS COMPLETAS." — ❌
37. "Mãos em 1ª pessoa só aparecem em 1ª pessoa." — ✅
38. O usuário baixou o pacote **Universal Base Characters [Standard]** (CC0) e quer ele no jogo: Lúcia com o corpo FEMININO, o jogador e o Caio com o MASCULINO, "vários personagens", e "animação muito bem feita". — ❌ pacote já está em assets/characters; falta usar (tarefa B)
39. "Não deixa ele mudar e fazer animação ruim e mudar e continuar com a mão antiga. Tem que ter a MÃO DO PERSONAGEM DE VERDADE." — ❌ regra obrigatória (tarefa B)

## Pedidos sobre a Lúcia (sobrevivente exclusiva)
40. Um NPC "que nem Fortnite" que vem atrás de mim, "MUITO INTELIGENTE". — ✅ Lúcia (antes Ana)
41. Botão **Chat** para ver o que ela está fazendo (pegou madeira, etc.). — ✅
42. O chat mostra os **pensamentos** dela. "Ela nasce bem burra/perdida." Ela pensa "Onde eu estou? Que é isso? Estou no mundo pré-histórico", descobre que está num jogo inspirado em ARK, pesquisa (só ela pesquisa), e começa a fazer coisas. — ✅ v0.7/v0.8
43. "O chat salva TUDO, com todos os pensamentos, pra eu ver." — ✅ salvo no jogo
44. "MUITOS tipos de pensamentos, mesmo se acontecer a mesma coisa ela pensa coisas diferentes." — ⚠️ gerados e variados; melhorar muito mais
45. Nome: **Lúcia**. — ✅
46. "Reseta o que ela fez. Ela nasce do zero, com consciência própria." — ✅
47. "Ela só vem me encontrar bem depois, quando domar um Pteranodonte ou Argentavis." — ✅
48. "Eu consigo ver ela no mapa só se ela for da minha tribo." — ✅
49. "Eu posso me comunicar de longe com ela (vem aqui logo) e ela se apressa para pegar um voador." — ✅ v0.8
50. "Eu NÃO consigo ver os pensamentos nem escrever nem mandar mensagens prontas no chat." — ⚠️ causa achada na v1.1 (mundos antigos não tinham a Lúcia). O usuário disse depois que continuava sem funcionar. CONFIRMAR NO CELULAR. Se ainda falhar, depurar com o usuário
51. "Ela responde 'te ouvi mas não entendi'. Eu quero várias respostas, ela responde TUDO, até se eu quiser ter filhos com ela." — ⚠️ v1.2 (respostas escritas à mão); melhorar
52. "Ela tem que ser MUITO, MUITO inteligente." — ❌ hoje é só um roteiro. Tarefa E

## Pedidos sobre o Caio e os outros NPCs
53. Um segundo NPC chamado **Caio**, "muito muito muito inteligente", que vem atrás de mim para fazer **tribo**. Eu NÃO vejo os pensamentos dele. — ⚠️ existe mas é simples
54. "Os bots precisam ser mais inteligentes pra caramba": construir casas BONITAS, demolir quando não usar mais, subir o nível, gastar pontos de atributo, fugir de dinos agressivos, beber água, matar dino para comer, fabricar várias coisas. — ⚠️ v1.0 fez uma primeira versão; usuário quer MUITO mais

## Pedidos sobre mundos, saves e online
55. "Erro crucial: se eu crio outro mundo, perco o meu. Quero backup." — ✅ v0.8: mundos separados e 10 backups
56. Online com amigos: abrir o servidor **no Godot pelo PC** e jogar **pelo celular**, com botão "servidor". "Não quero host que precisa fazer coisas difíceis." O PC precisa ficar aberto para o mundo progredir. — ❌ NADA feito ainda (tarefa F)
57. Trabalhar em equipe com várias contas de Claude. — ✅ GitHub + HANDOFF.md

## Regras que o usuário repetiu
- Sempre dar o arquivo/zip, sem enrolar.
- Nada de "melhorar pouco": é para melhorar MUITO.
- Não gastar o limite dele com testes demorados nem conversa.
- Tudo que uma IA fizer deve ser escrito no README.md (diário) para ele ver.

## Pedidos novos (depois que o usuário mandou as imagens de referência de UI)
58. O jogo NÃO está igual ao ARK; "falta muita coisa do ARK". O usuário mandou 8 imagens (em `docs/referencias/ui_e_personagens/`) mostrando como quer **personagens, interface/UI, itens e mapa**. Ele ainda vai mandar mais fotos. — ❌ Veja `docs/FALTANDO_ARK.md`
59. "O modo ALTO não está muito bonito." — ❌ tarefa D
60. "O modo POTATO deixa o jogo muito feio; preciso rodar com 1 GB de RAM." — ❌ tarefa D
61. "O HUD está feio." — ❌ tarefa H
62. "O botão de USAR só aparece em algumas ocasiões, mas tem que aparecer sempre." — ❌ tarefa H
63. "O botão de PULAR tem que ser maior." — ❌ tarefa H
64. "Os botões do ARK mobile não são redondos." — ❌ tarefa H (hoje usam `draw_circle`)
65. "A barra dos itens não fica ali (no lugar certo)." — ❌ tarefa H
66. Mais craftings: "essas fotos só têm alguns craftings, mas faltam muitos outros". — ❌ tarefa G
67. O usuário mandou 71 fotos de dinossauros e criaturas do ARK (juntadas em `docs/referencias/fotos_dinos_ark_1-71.pdf`) para **comparar com os dinos do jogo e deixar IGUAL**. — ❌ pendência 100 do quadro do README (tarefa A)
68. Várias criaturas dessas fotos podem não existir no jogo (wyvern, golem, grifo, mamute, aquáticos...). Conferir e adicionar. — ❌ pendência 101 (tarefa A)

## Reclamações novas do usuário depois de testar o jogo (v2.2) - LEIA, ele estava muito bravo
69. "O jogo ainda está feio, sem a textura que eu pedi (e as texturas já estão prontas)." — ❌ tarefa D
70. "Não tem o modo potato." — ❌ tarefa D
71. "O personagem ainda é aquele feito por código, feio. Não é o personagem que eu pedi. As mãos em 1ª pessoa também não são." — ❌ tarefa B
72. "O HUD está uma merda. O botão de USAR não faz nada (ex.: para abrir o mapa eu ATACO). O botão de pular está quadrado. Não está igual ao ARK." — ❌ tarefa H
73. "Na área de fabricar eu nem consigo descer (a lista não rola)." — ❌ tarefa H
74. Estrutura pedida: uma área só de CRAFT e a outra do INVENTÁRIO. Dentro do Inventário duas abas: o seu inventário e CRAFTAR. A aba Craftar tem todos os crafts do jogo mostrando o nível que libera e quanto de cada recurso o jogador tem. A Mochila tem só Inventário e Configurações. — ❌ tarefa H
75. "Ainda faltam craftings, itens e construções, muita coisa." — ❌ tarefa G
76. "As fotos dos itens você pegou da foto do ChatGPT. Não é isso: aquela foto era só referência, tem que fazer vocês mesmos." — ❌ tarefa G
77. "A maioria dos dinos anda de COSTAS, a animação é uma merda, e eles ficam olhando teleguiados com a BUNDA para mim (se for me olhar, é com a CABEÇA)." — ⚠️ orientação corrigida na v2.3 (modelos olhavam para -Z e o jogo usa +Z); falta o usuário confirmar. Olhar com a cabeça: ❌
78. "Ainda tem dinossauros feios por aí. Eu disse para REMOVER e deixar só os realistas." — ❌ tarefa A
79. "Eu NÃO quero ver o pensamento do Caio e ele NÃO vai vir até mim. Eu só disse que o Caio é para ser o mais inteligente: construir mansões, conseguir domar giga sem trapaça, etc." — ❌ tarefa E
80. "Eu tenho 4 Claudes. Cada um tem que fazer pelo menos 15 pendências muito bem feitas para terminar logo, porque vocês fazem uma e acaba o limite. Faça o máximo possível." — regra para todos
81. "Esperava mais de vocês, uma equipe de 4 Claudes. Todos andam de costas e os dinos feios ainda estão no jogo." — dados: são as pendências 69 a 79
82. "Os dinos ainda me olham virando o CORPO INTEIRO." Tem que virar só a cabeça. — ❌ tarefa A
83. "O dilofossauro está com veneno mas não sai nada da boca dele, era para sair o negócio verde. Várias coisas que eram para sair efeito não saem." — ❌ tarefa A
84. "Ainda tem os dinossauros feitos por código, aqueles feios do início. Eu só quero os realistas, os que eu consegui com o modelo grátis (.glb)." — ❌ tarefa A
85. "Eu não estou vendo muitos dinossauros." — ❌ tarefa A/C
86. "O mapa The Island não é assim: tem praia, tem um monte de coisa. Façam o mapa igual. E ainda faltam os quatro mapas." — ❌ tarefa C
87. "Ainda falta botar textura, falta otimizar porque ainda está travando muito." — ❌ tarefa D
88. "A foto da mochila nem aparece." — ❌ tarefa H
89. "Em primeira pessoa aparece a antiga mão feita por código de novo, a que parece de massinha. Eu quero tudo novo, tudo que eu importei em glb." — ❌ tarefa B
90. "O personagem está muito ereto, só mexe as pernas para frente e para trás. Quero animação boa: mexe as mãos, mexe os dedos, quando está parado respira." — ❌ tarefa B
91. "Eles não devem começar com roupa: Lúcia, meu personagem e os bots. Homem começa só de cueca, mulher só de top e calcinha. As roupas são fabricáveis (blindada, de banho, de pano, de couro etc.)." — ❌ tarefas B e G
92. "Deixem o jogo igual ao ARK, só que muito otimizado. Falta muita coisa." — regra geral

## Mensagem do usuário depois de testar a v2.6/2.7 no celular (com prints em docs/referencias/prints_do_usuario/)
93. "Meu CELULAR CRASHOU. Não crasha nem no ARK normal. A otimização está uma merda." — ❌ PRIORIDADE MÁXIMA (GERAL/D)
94. "Quero RESOLUÇÃO para enxergar mais longe e QUALIDADE da imagem: mesmo no modo alto fica borrado, só clareia." — ❌ tarefa D
95. "Os dinos só mexem a cabeça agora, mas quando eu vou muito para o lado ainda mexem o corpo. E só os DOMADOS devem me olhar: dino que não é meu me olhar não tem sentido." — ❌ tarefa A
96. "A Lúcia está sem roupa, não anda, não constrói casas/mansões, não faz muita coisa. Quero ela MUITO PRO PLAYER: domar spino, boleadeira, domar ptero, argentavis, thylacoleo, tudo, aprendendo com os erros." — ❌ tarefa E
97. "Agora o mais importante é terminar as ANIMAÇÕES: correndo só mexe o braço inteiro; cadê cotovelo, dedos, costas, joelho, pé? Nos dinos igual: correndo é feio, sem mordida, sem subir no dino." — ❌ tarefas A e B
98. "Não tem todas as selas de dinossauro (tem que encaixar certinho em cada um) e não tem todos os dinossauros: coloquem todos que mandei." — ❌ tarefas A e G
99. "Quando bato na árvore só saem coisas marrons. A árvore tem que ficar marcada, afinar, cair, e depois de um tempo o tronco some." — ❌ tarefa G
100. "Ainda vejo dinos feios: quetzal, dodô, paquicefalossauro." — ❌ tarefa A (provavelmente build antigo no celular, conferir)
101. "Só tem uma ilha: imagine com as quatro (Valguero, Ragnarok, The Island, Fjordur). No mapa quero o formato certinho e as zonas não desbloqueadas em AMARELO escondidas, com o nome de cada mapa; oceano grande entre eles; no CENTRO uma ilha com a Indominus (vou mandar o glb)." — ❌ tarefa C
102. "Não pode ter tanta árvore, não tem redwood na The Island e não pode ser tão bonito porque trava. OTIMIZA." — ❌ tarefas C e D
103. "Não quero os nomes dos dinos em cima deles: quero reconhecer de longe só pela aparência, só com a luneta (spyglass)." — ❌ tarefa A/H
104. "Quero o jogo parecido com o vídeo do TikTok (floresta de outono) das imagens ref_09 e ref_10." — ❌ tarefa D/C
105. "Eu só entrei na água e os raptores/carnotauro que me seguiam não vieram." — ❓ conferir (dinos de terra não nadam, como no ARK)

