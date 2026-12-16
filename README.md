# PRIMAL SURVIVAL — v1.5

> **REGRA 102 (TODAS AS IAS): SEMPRE COMPARAR O DINO QUE VOCÊ FEZ COM O DAS FOTOS antes de dizer que está pronto. Engordar não é parecer com o ARK.**
>
> **DIÁRIO DAS IAs:** toda IA que mexer no jogo escreve aqui embaixo, no fim deste arquivo, uma seção nova (`## v1.6`, `## v1.7`...) contando o que fez. Veja também o `HANDOFF.md` (o que falta e quem faz o quê).

## QUADRO DE PENDÊNCIAS (o que falta no jogo, com % de progresso)

**Como usar (todas as IAs):**
- Ao mexer num item, atualize a coluna **%** (use 0, 25, 50, 75 ou 100) e escreva na coluna **Obs.** quem fez e em qual versão.
- Quando chegar em **100%**, **tire a linha daqui** e coloque na lista **✅ CONCLUÍDO** logo abaixo.
- Se descobrir uma pendência nova (ou o usuário pedir algo novo), **adicione uma linha** com 0%.
- Atualize também a linha **Progresso geral** (média das %).
- As % iniciais são uma ESTIMATIVA feita ao montar este quadro (a partir do histórico das versões). Se achar que está errada, corrija e explique na Obs.
- Detalhes de cada item: `HANDOFF.md` (tarefas A a H), `docs/FALTANDO_ARK.md` e `docs/PEDIDOS_DO_USUARIO.md`.

**Progresso geral: ~71%** (89 pendências abertas, média 54%; mais 49 ✅ concluídas; falta ~29% para terminar). Menu igual às fotos do ARK (abas com ícones, Engramas por nível, Estatísticas, Inventário com Crafting) ainda pendente.

| # | Tarefa | Pendência | % | Obs. |
|---|---|---|---|---|
| 15 | B | Caio e os outros sobreviventes com aparência sorteada e fixa (corpo, pele, cabelo) | 75% | v2.4: 8 aparências fixas (cabelo, cor do cabelo, pele clara/escura, roupa) escolhidas pelo nome; homens e mulheres separados. Falta mais variedade de corpo |
| 17 | B | Personagens VESTIDOS como no ARK (cáqui, barba, rabo de cavalo, armaduras) | 75% | v2.5: personagens COMEÇAM só de roupa íntima; a roupa aparece conforme a armadura equipada (`GlbHuman.set_outfit`). Faltam mais peças fabricáveis (pano, couro, blindada, banho) |
| 18 | B | Escolha de pele clara/escura no menu Perfil | 75% | — v3.3 a v3.6 (ver seções no fim) |
| 19 | B | Animações do corpo inteiro: parado, andar, correr, agachar, pular/cair, nadar | 75% | v2.5: corpo novo respira parado, dedos relaxados e vivos (fecham ao segurar algo), tronco levemente inclinado, braços e quadril balançam ao andar (`glb_human_sync.gd`). Falta animação própria de ações (bater, arco, comer...) |
| 20 | B | Animações de ação: bater, machado, picareta, comer, beber, arco, dano, dormir, morrer | 10% |  |
| 21 | B | Animações de montar, construir, conversar, acenar, sentar | 0% |  |
| 22 | B | Mãos e braços de VERDADE em 1ª pessoa (do mesmo modelo do personagem) | 75% | v2.5: braços, mangas e mãos de verdade em 1ª pessoa (mesmo corpo do personagem), dedos fecham no cabo (`GlbHuman.build_fp`). Falta afinar o encaixe de cada ferramenta |
| 23 | B | Ferramentas na mão do jeito certo (lâmina para frente, arco na esquerda) | 75% | v2.4: ferramenta presa no osso da mão (`GlbHuman.hold`, poses em `HAND_POSE`); falta conferir cada ferramenta no jogo |
| 24 | C | Ilha com as 4 regiões (Island, Fjordur, Valguero, Ragnarok) como na ref_08 | 75% | v4.0: 4 ilhas + ilha central no mundo (`tools/map_ref/make_map.py`); falta mais detalhe nas 3 ilhas de fora |
| 25 | C | Cachoeiras grandes com lago | 80% | v5.8-6.1: cachoeiras animadas com lagoa nas 4 ilhas (Valguero 12, The Island, Ragnarok 6). Falta: cachoeira gigante com lago grande como a foto 2 |
| 26 | C | Floresta de sequoias vermelhas e bosque de árvores rosa | 85% | v5.2/6.4: sequoias gigantes na Redwood da The Island (marrom, no centro) e cerejeiras rosa em manchas. Falta: conferir no celular |
| 27 | C | Vulcão com lava e desfiladeiros de basalto | 90% | v6.5: colunas de basalto em volta da cratera dos vulcões (The Island e Ragnarok), lava, rios de lava, sem neve |
| 28 | C | Planalto de rochas claras com cascatas e lago turquesa | 70% | v5.3/5.4: Valguero com mesas calcárias em degraus, cachoeiras e lagoa turquesa. Falta água de verdade nas lagoas |
| 29 | C | Deserto de pedra laranja | 75% | v6.0/6.3: deserto laranja da Ragnarok com dunas, mesas e abismo do Wyvern (a confirmar). Falta pedra laranja esculpida |
| 30 | C | Neve e gelo com cristais e costelas gigantes | 60% | v6.5: aglomerados de cristais de gelo e costelas gigantes (esqueleto enterrado) na neve da The Island, Valguero e Ragnarok. Falta: cavernas de gelo com cristais por dentro |
| 31 | C | Castelos, pontes, torres de pedra e ruínas (castelo/ponte = Fjordur; torres e ruínas da Valguero feitas em v5.4, a conferir com o dono) | 10% |  |
| 32 | C | Aldeia de casas de madeira, costas e praias (aldeia = Fjordur, não The Island) | 0% |  |
| 33 | C | Cavernas variadas (cristal, gelo, lava, bioluminescente, labirinto, ninho de wyvern, mina) | 25% |  |
| 34 | C | Lugares secretos (mais e melhores que os 10 atuais) | 70% | v6.6: 10 antigos + 18 escondidos nos cenários (lagoas das cachoeiras, cristais, costelas de gelo, basalto de vulcão), com tesouro raro. Faltam secretos dentro de cavernas |
| 36 | D | Modo BATATA: leve (1 GB de RAM) e ainda bonito | 75% | v2.6: menu mostra Batata 🥔 (1ª opção) e a opção de qualidade tem 5 níveis; falta medir o consumo no celular — v3.3 a v3.6 (ver seções no fim) |
| 41 | D | Corrigido e CONFIRMADO: ver através de pedras, folhas, arbustos e árvores | 50% |  |
| 42 | E | Chat da Lúcia funcionando no celular (ver pensamentos, escrever, mensagens prontas) CONFIRMADO | 50% |  |
| 43 | E | Lúcia: pensamentos muito variados, ligados ao que acontece | 50% |  |
| 45 | E | Lúcia: evolução (nasce perdida, pesquisa, descobre o jogo, aprende, doma voador, cercado) | 50% |  |
| 48 | E | Caio muito inteligente, vem formar tribo (pensamentos escondidos) | 50% | v2.6: Caio NÃO vem procurar o jogador e os pensamentos dele ficam ocultos; falta ele construir mansões e domar Giga sem trapaça |
| 49 | E | Bots: casas bonitas | 75% | v7: MANSÕES (4x3 e 4x4, mais camas, caixas e fogueiras) para o Caio e bots nível 12+ |
| 50 | E | Bots: demolir o que não usam mais | 75% | v7: bot demole acampamentos velhos longe da casa (recupera metade do material) e demole a casa quando você manda ("demole a casa"); falta decidir sozinho quando uma casa não serve mais |
| 52 | E | Bots: fugir de dinos agressivos, beber água, caçar para comer | 50% |  |
| 53 | E | Bots: fabricar muitas coisas e cozinhar | 75% | v7: bots cozinham ensopado, sopa e ração; falta fabricar mais itens |
| 54 | F | Botão "Criar sala" no PC (servidor + jogador) | 0% |  |
| 55 | F | Botão "Entrar" no celular (digitar o IP) | 0% |  |
| 56 | F | Sincronizar jogadores, dinos, bots, construções e inventários | 0% |  |
| 57 | F | Ajuda na tela: Wi-Fi, Tailscale, playit.gg | 0% |  |
| 59 | G | Ferramentas (picareta/machado de pedra e metal, lança, besta, espada, estilingue, bússola, luneta, cantil...) | 75% | v4.6: machado, picareta, espada e lança de metal; faltam besta, estilingue, bússola — antes: v1.6: machado, picareta e lança de sílex, clava reforçada; faltam metal, besta, espada, estilingue, bússola |
| 62 | G | Móveis e estações (forja, mesa de ferreiro, almofariz, bancada de química, panela, fabricador, cama...) | 50% | v7: forja (lingote fundido nela), tanque de água, canteiros (plantam e colhem), lampião, torreta automática, espinhos; faltam mesa de ferreiro, almofariz, geladeira e gerador |
| 66 | G | Itens prioridade 2 (rifle, pistola, torretas, gerador, geladeira, incubadora) | 50% | v7: rifle de cano longo, fuzil de assalto e de precisão, escopeta, pistola de dardos, estilingue e torreta; falta gerador |
| 67 | G | Itens prioridade 3 (Tek, artefatos, troféus, cosméticos, eventos) | 0% |  |
| 68 | G | Ícones realistas de TODOS os itens como nas referências | 50% |  |
| 72 | G | Doma completa (efetividade, torpor, ração, narcótico, tempo) | 75% | v7: narcóticos, sedativos e boleadeira funcionam; falta efetividade completa |
| 74 | G | Montaria com sela (andar, correr, atacar, voar, descer) | 50% | v3.0/v3.1: sela visível por dino e o cavaleiro senta nela; falta andar/atacar/voar montado com a sela |
| 75 | G | Tribo (membros, cargos, proteção das estruturas) | 50% |  |
| 76 | G | Construção com encaixe (snap) e estruturas com vida e dono | 25% |  |
| 78 | H | HUD bonito (visual das referências) | 25% |  |
| 87 | H | Tela Inventário (grade, busca, filtros, peso, Soltar tudo) | 75% | v7: busca, filtros por categoria e Soltar tudo do filtro; falta ordenar |
| 88 | H | Tela Fabricação (categorias, descrição, ingredientes, fila, Criar) | 50% | — v3.3 a v3.6 (ver seções no fim) |
| 91 | H | Painel da Estrutura (fogueira: ligar/desligar, dono, vida) | 75% | v7: painel na Fabricação com a estação mais perto, dono e acender/apagar a fogueira (salvo no save); falta mostrar vida da estrutura |
| 93 | H | Inventário da criatura (nível, atributos "+", itens, sela) | 75% | v7: criatura NOCAUTEADA abre o inventário dela (comida e narcobagas: +1, +10, Tudo, Retirar e Forçar); ela come sozinha no ritmo da espécie e usa narcobaga quando o torpor cai; criatura DOMADA guarda qualquer item até o peso de carga; botão "Inventário da montaria" aparece quando você está montado. Falta salvar o inventário no save e mostrar peso na barra |
| 94 | H | Tela Tribo, Chat de tribo, Missões, Estatísticas | 50% | v4.6: tela Tribo (membros, vida, Seguir/Esperar/Trabalhar); faltam cargos, chat de tribo e missões |
| 96 | H | Menu principal (Jogar, Criar mundo, Opções, Guia, Sair), Pausa e Opções (Áudio, Gráficos, Controles, Jogo) | 50% |  |
| 97 | H | Personalizar HUD e trocar itens de slot CONFIRMADOS no celular | 75% |  |
| 98 | H | Analógico (anel parado, só a bolinha mexe) CONFIRMADO no celular | 75% |  |
| 99 | GERAL | O jogo inteiro IGUAL AO ARK (visual, interface, itens, sistemas) | 10% |  |
| 105 | A | OSSOS: esqueleto (Skeleton3D) em TODOS os modelos, com os mesmos nomes de ossos em todos | 0% | Ver "O QUE FAZER" |
| 114 | A | Versões LEVES de cada modelo (3 mil e 6 mil triângulos, textura 512) e LOD, para o celular não travar | 0% | Cada modelo tem ~19 mil triângulos |
| 119 | B | TROCAR o personagem do jogador, da Lúcia, do Caio e dos outros pelo do pacote `assets/characters` (hoje ainda é o feito por código, feio) | 75% | v2.4: jogador, Lúcia, Caio e bots usam o modelo do pacote `assets/characters`; confirmar no celular |
| 120 | B | Animações do personagem estão ruins: refazer completas (andar, correr, bater, nadar, pular...) | 50% | v2.5 a v2.10: animações de andar/correr/parado refeitas; faltam as de ação (bater, comer, arco, dormir) |
| 121 | B | Mãos em 1ª pessoa AINDA não são as do personagem (tem que ser os braços e mãos do mesmo modelo) | 75% | v2.5: braços e mãos de verdade em 1ª pessoa; confirmar no celular |
| 124 | E | CAIO: NÃO vem até o jogador e os pensamentos dele ficam ocultos. Ele é o MAIS inteligente: constrói MANSÕES, doma GIGAS sem trapaça (sem cheat), fabrica, sobe de nível, etc. | 75% | v4.6: Caio constrói mansões; falta doma de Giga sem trapaça — antes: v2.6: não vem até o jogador, pensamentos ocultos; falta mansões e doma sem trapaça |
| 127 | H | Tela de CRAFT: a lista não rola (não consegue descer). Estrutura pedida: Mochila com abas INVENTÁRIO e CONFIGURAÇÕES; dentro de Inventário duas sub-abas: MEU INVENTÁRIO e CRAFTAR. Craftar lista TODOS os crafts do jogo com o nível que libera e quanto de cada recurso o jogador tem | 75% | — v3.3 a v3.6 (ver seções no fim) |
| 128 | H | HUD AINDA não está igual ao ARK e o botão PULAR está QUADRADO. Conferir com um print do HUD do ARK Mobile (pedir ao usuário) | 75% | v7: HUD principal refeito igual ao ARK (punho, setas de pular, grade 5x2); falta o menu (abas com ícones, título e XP) e as telas igual às fotos |
| 129 | GERAL | REGRA DO USUÁRIO: cada IA tem que fazer NO MÍNIMO 15 pendências bem feitas (não uma só por limite). Fazer o máximo possível | 0% |  |
| 134 | B | Em 1ª pessoa ainda aparece a mão ANTIGA feita por código (parece massinha). Tem que ser SÓ a mão do personagem do pacote | 75% | v2.5/v2.8: mão antiga trocada; confirmar no celular |
| 135 | B | Personagem ereto demais: ele só mexe as pernas para frente e para trás. Quero animação BOA: braços balançam, DEDOS mexem, respira parado (peito sobe e desce), postura natural | 50% | v2.5 a v2.10: respira, dedos, passo e corrida articulados; falta peso, quadril e animações de ação |
| 136 | B | Roupas: o personagem, a Lúcia e os bots NÃO começam vestidos. Homem começa só de CUECA; mulher só de TOP e CALCINHA. As roupas são FABRICÁVEIS (pano, couro, blindada, de banho...) e aparecem no corpo | 75% | v2.5: começam só de roupa íntima; a roupa fabricada aparece ao equipar; confirmar no celular |
| 137 | C | A ilha do jogo não é como The Island do ARK: tem que ter PRAIAS e tudo que a The Island tem. Fazer igual, com as fotos de referência | 90% | v5.0: relevo, vulcão, rios, cavernas em buraco, 12 obeliscos, neblina do mapa, lat/lon na tela. Falta: ilhas pequenas com nome, árvores com textura/sem flores espalhadas |
| 138 | C | Faltam os QUATRO mapas (The Island, Fjordur, Valguero, Ragnarok) como na imagem de referência ref_08 | 75% | v4.0: os 4 mapas existem (Island pelo pergaminho; Fjordur/Valguero/Ragnarok pela imagem dos 4 mapas) |
| 139 | D | O jogo continua TRAVANDO muito: otimizar de verdade (menos objetos, menos triângulos, LOD, sombras, culling, limite de bichos) | 40% | — v3.3 a v3.6 (ver seções no fim) |
| 141 | GERAL | O jogo tem que ficar IGUAL AO ARK porém muito OTIMIZADO. O usuário reclama que falta muita coisa e que só aparece o que NÃO é o novo (tudo importado em .glb tem que aparecer) | 0% |  |
| 142 | GERAL | O CELULAR DO USUÁRIO CRASHOU no modo Alto (nem o ARK normal crasha). OTIMIZAÇÃO/MEMÓRIA é a PRIORIDADE MÁXIMA: texturas menores e comprimidas, poucos objetos, poucos dinos por vez, descarregar o que está longe | 75% | v2.8 (Claude do chat): cada dino carregava 3 texturas de 2048x2048 (67 MB descomprimidos, 3,3 GB se todos carregassem). Agora 1024/512/256 (tools/shrink_glb.py): ~12x menos memória e GLBs de 121 MB para 44 MB. Faltam: limitar dinos carregados ao mesmo tempo, descarregar longe, medir no celular — v3.3 a v3.6 (ver seções no fim) |
| 153 | B | Personagem SEM ARTICULAÇÃO: ao correr só mexe o braço inteiro. Tem que dobrar COTOVELO, DEDOS, costas, JOELHO e PÉ | 75% | v2.9/v2.10: cotovelo, joelho e costas dobram na corrida; confirmar no celular |
| 154 | E | LÚCIA está BRANCA, sem roupa/textura e PARADA (não anda). Tem que andar, vestir, construir casas e MANSÕES bonitas | 60% | v3.3 (Claude do chat): branca = faltavam 2 texturas do personagem (corrigido). PARADA = simulei 6 min: travava coletando/bebendo para sempre; agora um vigia desiste do alvo em 45 s (bot_manager.gd _watchdog); ela pegou o machado na simulação. Falta confirmar no celular e construir casa/mansão |
| 155 | E | LÚCIA muito PRO player: domar SPINO, usar BOLEADEIRA, domar PTERO, ARGENTAVIS, THYLACOLEO, TUDO; aprender com os erros. Hoje ela é burra | 75% | v7 (Claude E+H+G): Lúcia olha o céu, faz boleadeira, derruba o voador, nocauteia (flecha ou porrete), alimenta, faz e coloca a sela e vem te procurar; doma mais rápida; também doma outros bichos. Falta testar o ciclo inteiro jogando. |
| 156 | C | MAPA do jogo: mostrar só o FORMATO e o NOME de cada mapa; o que ainda NÃO foi desbloqueado fica AMARELO e escondido. Oceano GRANDE entre os mapas. No CENTRO uma ilha com a INDOMINUS (o usuário vai mandar o .glb) | 90% | v5.0: nome + formato; amarelo; neblina que revela andando (salva no jogo); ilha central secreta oculta até ser descoberta. Falta só o .glb do Indominus (o dono manda) |
| 157 | C | Os QUATRO mapas juntos (The Island, Fjordur, Valguero, Ragnarok) SEM travar: carregar só o que está perto (chunks), com LOD | 50% | v4.0: mundo 2920 m com chunks, mapa assado (abre em ~3,7 s), minimapa em PNG, 55% das árvores |
| 158 | A | EXIGÊNCIA: animações de ataque de VERDADE (abrir/fechar a boca, mexer o pescoço) sem esticar o modelo como massinha. Corpo todo se move rígido; no futuro trocar pelos modelos NOVOS COM ANIMAÇÃO PRONTA que o usuário vai mandar | 90% | v7.15: 25 dinos/animais com esqueleto automático (boca com mandíbula, andar, correr, morder/cabeçada por ossos, sem esticar). Faltam eoraptor, therizinosaur (garras), terror_bird e pescoçudos/aquáticos/voadores |
| 159 | A | Montar no dino: animação de subir e sentar em CADA dino; hoje o jogador fica 'voando' acima do dino | 50% | v7.16: conferido por foto (parassauro): jogador sentado na sela, sem flutuar; já existe pulo de subida (0,8 s) e dino agacha ao montar. Falta animação própria por dino |
| 160 | A | Trocar os dinos pelos NOVOS modelos com animação que o usuário mandou; remover os antigos duplicados | 90% | v7.5: 11 dinos novos no jogo (rex, giganotosaurus, allosaurus, stegosaurus, mammoth, raptor, parasaur, pteranodon, tapejara, titanoboa, triceratops). FALTAM: ankylosaurus novo (60 mil triângulos, sem esqueleto) e deinonychus novo (veio .blend); os modelos ANTIGOS destes já têm esqueleto próprio (v7.15) |
| 161 | D | Texturas de tronco/folha/pedra aparecerem no CELULAR (antes só no editor: o .jpg cru não existe no app) | 80% | v7.1: carregamento corrigido; falta o usuário confirmar no celular |
| 162 | D | Menos flores/grama pesando; flores só em manchas pequenas | 80% | v7.1: flores 4x mais raras e só em ~15% do terreno |
| 163 | D | Árvore cortada duplicava (uma caía e outra ficava em pé) | 90% | v7.1: corrigido; confirmar no celular |
| 164 | D/H | Inventário/Engramas/Craftar travando 10-20 s ao abrir ou aprender; meta 90 FPS | 75% | v7 (H): Craftar e Engramas em páginas com busca (abrem em ~70 ms no teste); v7.1 (D): mundo congela com a tela aberta; falta medir no celular |
| 165 | H | Fotos (ícones) em TODOS os itens: só 96 ícones para ~640 itens. Mochila, engrenagem e construções sem foto. Gerar ícones a partir dos modelos 3D | 75% | v7 (H): 96 ícones embutidos no código + ícone parecido pintado com a cor do item para os outros (nenhum item fica sem foto, mesmo sem importação); falta o usuário confirmar no celular |
| 166 | B | Mão em primeira pessoa não aparece; item na mão (clava etc.) segurado errado | 75% | v7.4: item na mão corrigido (clava, machado, picareta, lança, tocha, arco: a mão fecha em volta do cabo) e braços gravados em arquivo pronto para o celular (`fp_arms_m/f.res`). Falta o usuário CONFIRMAR no celular que a mão aparece; se ainda sumir, mandar print |
| 167 | C | Mapa-múndi com a imagem do mapa, reconhecível; tela de escolher onde renascer ao morrer; mapa do Island muito confuso; ver Redwood/outros lugares com dinos diferentes | 40% | v5.0: `World.respawn_regions()` já entrega a lista (Zona Sul/Norte/Leste/Oeste) das ilhas visitadas para a tela de morte (letra H) e camas; falta a tela de escolher |
| 169 | G | Itens com modelo 3D realista e foto 2D no inventário; nome sem cortar ('Picareta' não 'Pica') | 0% | |
| 170 | A/B | Sela larga demais (parece uma mesa/plataforma azul acima do bicho) e cavaleiro com os braços levantados perto da cabeça ao montar; falta a pose sentada de verdade com as pernas dos dois lados | 75% | v7: sela com metade da largura; estegossauro, kentrossauro e triceratops apontavam para o lado errado (corrigido; 47 montarias conferidas em foto); braços do cavaleiro seguram as rédeas (no esqueleto novo o sinal da rotação é invertido); Quetzal e Pterodáctilo com o corpo inclinado (corrigido); sela do estegossauro/kentrossauro desceu para o lombo. Falta conferir no celular e a pose sentada completa |
| 171 | A | Raptor "anda de lado" montado e personagem flutuando sobre ele (relato do usuário) | 25% | v7: no teste de foto o raptor novo aponta para a frente (cabeça no +Z); não reproduzi o lado; precisa de foto/vídeo da montaria |
| 172 | D | Crash e 1 FPS ao jogar por um tempo (memória?) | 0% | v7: usuário relata fechar sozinho; medir memória no celular ao montar, abrir inventário e entrar em regiões novas |
| 173 | C | Fjordur igual ao ARK (fotos 54 e 110 do PDF) | 75% | v8.0: contorno, 3 ilhas + ilhotas, montanhas, lagos, rio, pinheiros, árvores de outono, mata escura, ilhota sombria. Faltam cachoeiras, castelos/ruínas, árvore gigante, aprovação do dono |

Legenda das tarefas: A = dinossauros | B = personagens, animação e mãos | C = mapa | D = texturas, gráficos e otimização | E = inteligência (Lúcia, Caio, bots) | F = online | G = itens, craftings e sistemas | H = interface (HUD e telas)

### O QUE FAZER NA TAREFA A (MUDOU na v1.9: LEIA ANTES DE MEXER)
O usuário conseguiu **67 modelos 3D prontos** (pasta `assets/modelos/`, tabela em `docs/MODELOS_3D.md`). Por isso **NÃO crie mais dinos do zero** e **não refaça formas**: as pendências de "fazer o dino" foram APAGADAS. Sobrou o que os modelos não têm: ossos, animações, colisões, cores e comportamento. Tudo tem que ficar **realista e completo**.

1. **Pendência 104 (ligar os modelos):** em `scripts/actors/creature.gd` (onde monta `visual`, perto da linha 97), se existir `res://assets/modelos/<id>.glb`, carregue com `load()`, instancie, gire para a frente ser **-Z**, centralize, ponha os pés em y=0 e escale para o `length` da espécie em `data.gd`. Se o arquivo não existir, continue usando o modelo antigo (o jogo nunca pode quebrar). Confira para onde cada modelo olha com `tools/glb_orient.gd` e anote a tabela de giro em `docs/MODELOS_3D.md`. Corte a base redonda do `allosaurus`. `smoke_main` e `test_all` têm que passar.
2. **Pendência 105 (ossos):** crie esqueleto em cada modelo (Blender ou script) com **os mesmos nomes de ossos em todos**: `root, hips, spine1..3, neck1..3, head, jaw, tail1..5`; bípedes: `thigh_L/R, shin_L/R, foot_L/R, arm_L/R`; quadrúpedes: 4 patas com 3 ossos; voadores: `shoulder, elbow, wrist, fingers`. Assim a mesma animação serve para vários dinos.
3. **Pendência 106 (colisões):** formas simples (cápsulas/caixas) para corpo, cabeça e cauda. Nada de usar a malha inteira (pesa). Dino grande não atravessa casa, árvore ou pedra e não fica preso no chão.
4. **Pendências 107, 108, 111, 112 (animações):** super completas e sem pé deslizando (passada ligada à velocidade). Parado respirando e olhando, andar, correr, deitar, dormir, atacar (morder, cauda, cabeçada, pisão), rugir, tomar dano, nocaute, morrer; voar, planar, pousar; nadar.
5. **Pendência 109 (comportamento realista):** exemplo que o usuário pediu: o dino corre atrás do jogador, o jogador entra na casa, o dino **bate a cabeça na parede**, balança a cabeça, fica **tonto uns 3 a 5 segundos** (parado, cambaleando, vulnerável) e depois volta a procurar. Também: derrapar ao frear, contornar obstáculos, farejar, olhar em volta, comer, beber, dormir à noite, andar em bando, fugir quando ferido, voltar para o território. Use as colisões da 106 (a CABEÇA é a parte que bate).
6. **Pendência 110 (cores):** ao menos 3 paletas por espécie (trocar a textura de cor ou aplicar matiz), sorteadas ao nascer e gravadas no save, mais raras: albino, escuro, dourado. Compare com `docs/referencias/fotos_dinos_ark_1-71.pdf`.
7. **Pendência 113:** cada criatura NOVA da tabela precisa de linha em `scripts/core/data.gd`. Copie a de uma espécie parecida e mude nome, tamanho, vida, dano, doma e onde nasce.
8. **Pendência 114:** celular fraco não aguenta dezenas de modelos de 19 mil triângulos. Faça versões leves e LOD (perto: normal; longe: leve). Modo BATATA usa a mais leve.
9. **Regra 102 continua:** depois de ligar, compare o dino no jogo com a foto. Se um modelo não parecer com o ARK, avise o usuário em vez de dizer que está pronto.
10. **Dino NOVO:** se for preciso criar algum, ele tem que ficar **igual a estes modelos** (mesmo estilo, textura colorida, ~19 mil triângulos).
11. **Antes de mexer em qualquer arquivo, baixe a versão mais nova do repositório** (outra IA pode ter mexido). Nunca sobrescreva arquivo de outra tarefa.

### ✅ CONCLUÍDO (itens que chegaram a 100%)
- **58** (G) Recursos do ARK (sílex, couro, pele, metal, cristal, obsidiana, pérola, polímero, quitina, óleo...) — v7: todos os recursos têm fonte (rochas, árvores, bichos) (v7). 100%
- **60** (G) Armaduras (tecido, couro, fibra, pele, quitina, metal) — v7: conjuntos de tecido, couro, fibra, pele, flak, obsidiana, anti-motim, hazmat, energia e metal (v7). 100%
- **61** (G) Estruturas de palha, madeira, pedra e metal (fundação, parede, teto, porta, janela, portão, rampa, escada...) — v7: seis materiais (palha, madeira, pedra, adobe, metal, energia) em todas as peças (v7). 100%
- **84** (H) Barras de status à direita com ícones (saúde, estamina, comida, água, peso, frio, calor, veneno) — v7: status só com símbolos que esvaziam, no centro de baixo, como no ARK (v7). 100%
- **95** (H) Mapa com latitude/longitude e sua seta — v7: mapa com Lat/Lon (grade real do ARK), ponto tocado e seta (v7). 100%
- **168** (H) HUD igual ao ARK: ÍCONES (coração de saúde, peso em kg, RAIO azul de estamina etc.), não barrinhas. PESQUISAR o HUD real do ARK antes. O usuário vai mandar fotos para uma pasta — v7: HUD igual à foto do ARK: símbolos embaixo no centro (estamina, peso, vida, fôlego, comida, água), mochila no canto, gaveta lateral, avisos no canto direito, grade 5x2, punho e setas (v7). 100%
- **155** (G) Catálogo completo do ARK: 474 itens (construções, armas, consumíveis...) com nível para liberar e visual 3D realista — v6/v7 (Claude E+H+G): catálogo com mais de 600 itens, todos com receita, engrama e ícone; recursos raros existem na natureza e nos bichos; cada arma usa a sua munição. (v7). 100%
- **86** (H) Roda de emotes — v7: roda de 8 emotes com balão sobre o jogador; o sobrevivente mais perto reage (teste automático) (v7). 100%
- **140** (H) A FOTO DA MOCHILA (o desenho/ícone da mochila e as imagens dos itens) nem aparece — v7: ícone da mochila embutido no código (aparece mesmo sem importação do projeto) (v7). 100%
- **63** (G) Consumíveis (sopas, sucos, ração, narcóticos, estimulantes) — v7: sopas, sucos, ração, chás, poções de cura, estimulantes, energéticos e sedativos que funcionam em bichos (v7). 100%
- **64** (G) Munição (flecha de pedra, de metal, narcótica, de fogo, virotes, dardos) — v7: flechas (pedra, metal, narcótica, fogo, obsidiana, energia), virotes, balas, cartuchos, dardos e pedras lisas; cada arma usa a sua munição (v7). 100%
- **46** (E) Lúcia: vem procurar o jogador só depois de domar voador — v7: só procura o jogador depois de domar o voador e fazer a sela (teste automático) (v7). 100%
- **44** (E) Lúcia: responde QUALQUER assunto, sem "te ouvi mas não entendi" — v7: muitas listas de falas, hora, contas, por quê, como faz, risadas, clima; ela lembra o que você repetiu, brinca, fica brava e de mau humor até você pedir desculpa (v7). 100%
- **47** (E) Comandos de longe ("vem aqui logo", espera, segue, doma, constrói casa, pega madeira) — v7: comandos de longe: construir casa/mansão, pegar madeira/pedra/fibra/fruta, esperar, seguir; fala com o Caio pelo nome (teste automático) (v7). 100%
- **51** (E) Bots: subir de nível e gastar pontos de atributo — v7: pontos gastos por personalidade (Caio: dano/vida; Lúcia: velocidade/peso) (v7). 100%
- **85** (H) Avisos grandes na tela: "NÍVEL AUMENTADO!", "LEVEL-UP DISPONÍVEL", "VOCÊ DOMOU: X!" (v7.0). 100%
- **89** (H) Tela Perfil/Você: nível, XP, pontos de atributo com botões "+" e pontos de engrama (v7.0). 100%
- **90** (H) Aba Engramas: nível para liberar, custo, pontos e botão Aprender, com filtro de categoria (v7.0). 100%
- **92** (H) Domar: barras de Domesticação e Efetividade, torpor e comida (v7.0). 100%
- **70** (G) Pontos de engrama a cada nível (5 + nível/2), nível máximo 105, engramas bloqueados com o nível para liberar (v6.9). 100%
- **71** (G) Pontos de atributo por nível para o jogador (vida, estamina, fôlego, comida, água, peso, dano, velocidade, fortitude, fabricação) e para a criatura, com botões "+" (v6.9). 100%
- **77** (G) Temperatura (calor/frio com roupa e fogueira), peso, fome, sede e estamina rebalanceada (v6.9). 100%
- **73** (G) Reprodução: macho e fêmea domados da mesma espécie, adultos e a menos de 14 m, namoram 45 s e aparece um OVO (uma sacola); USAR no ovo coloca para chocar (3 min); nasce um filhote domado que cresce em 10 min (v6.8). 100%
- **115** (A) Nenhum dino anda de costas: conferido em foto de TODOS os 65 modelos (cabeça sempre para a frente) (v6.7). 100%
- **118** (A) Todos os dinos conferidos em foto, parados e correndo (`tools/shot_all.tscn`); corrigido o efeito "saia" nas pernas dos saurópodes e gigantes (v6.7). 100%
- **106** (A) Colisões do dino: corpo, cabeça e cauda (caixas por dino); o jogador não atravessa; o dino contorna casa, árvore e pedra (v6.5). 100%
- **131** (A) Efeitos dos dinos: cuspe verde do dilofossauro, poeira nos golpes (mais forte nos grandes), nuvem ao rugir, jato de FOGO e de GELO nos dragões/wyverns, sangue (v6.4). 100%
- **82** (H) Barra de itens embaixo no centro, sem cobrir os botões (conferido em captura 1280x720) (v5.2). 100%
- **83** (H) Ícones de ação: Mapa, Grupo, Emotes e Opções, sem cobrir a barra de status (v5.2). 100%
- **79** (H) Botão USAR sempre visível (fica apagado quando não há nada para usar) (v5.1). 100%
- **80** (H) Botão PULAR bem maior, no canto do polegar (v3.4). 100%
- **81** (H) Botões de ação em retângulo arredondado (v3.4). 100%
- **35** (D) Texturas aplicadas: chão, troncos, folhas, rochas e construções (v3.3/v5.0). 100%
- **37** (D) Modo Alto: sombras, névoa, céu, água com espuma e normais, vegetação texturizada (v3.3). 100%
- **38** (D) Níveis gráficos com números no README (v1.6). 100%
- **40** (D) Otimização: MultiMesh, LOD, culling, resolução adaptativa, textura comprimida (v3.3). 100%
- **123** (D) Texturas ambientCG visíveis: chão, árvores, pedras, folhas e construções (v5.0). 100%
- **109** (A) Comportamento realista: bate a cabeça e fica tonto, derrapa, olha em volta, fareja o chão, dorme à noite, bando ataca junto, foge em grupo, come (v4.8). 100%
- **111** (A) Voadores: bater asa, planar (alterna batida e planeio), pousar e asas dobradas no chão (v4.7). 100%
- **145** (A) Dino selvagem não encara o jogador; só os domados olham (v2.9). 100%
- **146** (A) Sem nome em cima do dino selvagem; nome só ao mirar/domado (v2.9). 100%
- **107** (A) Animações base: parado (respira, olha), andar, correr, dormir, nocaute deitado e nadar (v2.1–v4.1). 100%
- **110** (A) Cores novas: 7 paletas por espécie (normal, quente, fria, musgo, escura, albina, dourada), sorteadas ao nascer; as raras são albino/escuro/dourado. 100%
- **108** (A) Animações de combate completas: morder, cauda, cabeçada, pisão, rugir, recuo ao tomar dano, nocaute, morrer (v4.5). 100%
- **149** (A) Correr, morder e montar (o dino se abaixa para subir e levanta) (v4.5). 100%
- **133** (A) Mais dinos no mapa: ~50% a mais em cada bioma (v4.4). 100%
- **150** (A) Bicho de terra para na beira quando o jogador nada, olha por até 9 s e desiste (v4.3). 100%
- **69** (G) Aviso ao bater: árvore balança a cada batida (v3.8). 100%
- **152** (G) Árvore afina a cada batida, CAI e o tronco some depois de ~25 s (v3.8). 100%
- ✅ Água estilizada no modo Alto (v3.3, pendência 39); modo Batata no menu (122, já existia); opções de resolução, distância e nitidez (143, v3.3)
- ✅ Selas de cada dino montável: 32 selas, uma por bicho (item, receita, engrama, ícone, visual) — v3.1
- ✅ Bichos de ÁGUA: 10 modelos cadastrados, nascem em água funda, nadam com animação e não saem da água — v3.2 (`tests/test_water`)
- ✅ Criaturas NOVAS cadastradas em `data.gd` (21 de terra + 10 de água + rinoceronte, pterodáctilo, meganeura e wyverns de veneno/luz) — v2.1/v3.2
- ✅ Dinos feios (de blocos) REMOVIDOS: só nascem os com modelo .glb (`tests/test_legacy`: 227 bichos, 57 espécies, nenhum feio) — v2.5/v2.9
- ✅ Modo BATATA aparece no menu de qualidade (Batata, Muito leve, Leve, Médio, Alto) — v2.6
- ✅ Ícones dos itens FEITOS POR NÓS (fotografados dos modelos 3D; nenhum recorte da imagem de referência): 53 itens + 32 selas — v2.6/v3.1 (`tools/make_icons.gd`)
- ✅ USAR com o mapa na mão abre o mapa (e todo item usável responde ao USAR) — v2.6
- ✅ Sem dinos "de massinha" no mundo (mesma verificação da 117) — v2.9
- ✅ Quetzal, Dodô e Paquicefalossauro (sem modelo realista) não nascem mais — v2.9
- ✅ TODOS os 67 modelos .glb do usuário estão no jogo (menos o `ninho_ovos`, que é objeto, e o `sem_nome`, que ele ainda não identificou) — v3.2
- ✅ Selas encaixando certinho em cada dino (altura, largura, inclinação medidas no modelo) — v3.0/v3.1
- ✅ Resposta ao usuário: o limite acaba rápido porque cada importação de modelos .glb no Godot leva ~5 minutos aqui e a conversa é enorme; por isso as IAs trabalham em partes pequenas e conferem tudo com testes
- ✅ Dino que olha para o jogador tem que virar a CABEÇA/corpo para ele (nunca ficar de traseira olhando) (v2.7: idem, estados ALERTA e AMEAÇA e olhar em volta parado usam só a cabeça)
- ✅ Dinos NÃO podem virar o CORPO INTEIRO para olhar o jogador: quando olham, é só a CABEÇA/pescoço que gira (v2.7 Claude do chat: shader gira só cabeça, pescoço e tromba em volta do pescoço (até ~63 graus); o corpo só vira devagar se o alvo está muito para o lado. Conferido por foto no rex, mamute e braquiossauro)
- ✅ Cabelos, barba e sobrancelhas do pacote presos ao esqueleto da cabeça (seguem o corpo) — v2.4
- ✅ Lúcia usa o corpo FEMININO do pacote (cabelo preso, top bege, calça, botas) — v2.4
- ✅ Jogador usa o corpo masculino do pacote `assets/characters` (barba, camisa cáqui, calça, botas) — `GlbHuman`, v2.4
- ✅ Os 67 modelos `.glb` estão ligados no jogo (`GlbModel`): giram para -Z, pés no chão, tamanho pela espécie, base redonda do alossauro cortada; se faltar o arquivo, usa o dino antigo (v2.0). Conferi por foto a direção da cabeça dos 67; giros manuais em `YAW_FIX`
- ✅ 67 modelos 3D de dinos recebidos do usuário, renomeados para os IDs do jogo e colocados em `assets/modelos/` com a tabela em `docs/MODELOS_3D.md` (v1.9)
- ✅ Lista das criaturas das fotos que ainda não existem no jogo (wyverns, golems, grifo, mamíferos, aquáticos, insetos...): `docs/COMPARACAO_FOTOS.md` seção 2 (v1.7)
- ✅ Dinos pequenos e restantes (dodo, compy, oviraptor, troodon, kentrosaurus, amargasaurus, pachy...) com cores e olhos como no ARK (v1.8)
- ✅ Herbívoros (trike, stego, parasaur, bronto, diplodoco, titanossauro, anquilossauro, iguanodonte...) com folho grosso, placas separadas e grandes, crista longa do parassauro e olhos proporcionais (v1.8, conferido em fotos)
- ✅ Carnívoros (rex, raptor, carnotauro, alossauro, spino, giga, baryonyx...) com cabeça, corpo, pernas, olhos e cores como no ARK; rex mais alto e com cabeça maior (v1.8, conferido em fotos)
- ✅ Voadores (argentavis, pteranodonte, quetzal, tapejara, dimorphodon): asas abertas e dobradas, penas/dedos, cabeça, crista, papo, dentes e garras (v1.7; conferir no celular)
- ✅ Animação dos voadores: bater asa, planar, pousar e asas dobradas no chão (v1.7)
- ✅ Folha dos 48 dinos preenchida em `docs/ESPECIES.md` (cor, marcas, formato; v1.6)
- ✅ Chão suave sem blocos e montanhas arredondadas (v0.6)
- ✅ Mapa virou ITEM (não botão) e só mostra a tribo (v0.6/v0.8)
- ✅ Pedra grande exige machado/picareta; dinos comuns não entram na água (v0.6)
- ✅ Mini-teleporte nas rampas corrigido (v0.8)
- ✅ Fibra vem do mato, não da árvore (v0.8)
- ✅ Recolher estrutura devolve o item (v0.8)
- ✅ Mundos separados e 10 backups por mundo (v0.8)
- ✅ Nome Lúcia e reset dela do zero (v0.8)
- ✅ Argentavis adicionado (v0.9); tocha acende luz (v0.9)
- ✅ Botão de Câmera 1ª/3ª pessoa

Abrir no Godot 4.3+: extraia o zip > Importar `project.godot` > Executar. (Na primeira abertura o Godot importa os ícones e modelos: leva alguns segundos.)
Ao exportar APK, em Exportar > Recursos > "Filtros para exportar arquivos não-recurso": `*.vxm,*.bin`.

## O que mudou na v0.6
- Chão suave (sem blocos), montanhas arredondadas com rocha nas encostas e neve nos picos, LOD de terreno por distância. A colisão usa a mesma malha que você vê (acabaram os blocos invisíveis).
- Mapa refeito: sem áreas só de pedra; costa irregular; campo atrás da praia de spawn para ter carnívoros por perto.
- Personagens estilizados (jogador e sobreviventes) com roupas diferentes.
- HUD no estilo ARK mobile: só o botão da Mochila (e o Chat do sobrevivente). Mochila com abas Inventário (boneco + slots de armadura + barra de atalhos), Fabricar, Perfil e Configurações. Ícones reais dos itens. Mapa é um ITEM (fabrique em Fabricar e use).
- Analógico fixo: o anel fica parado e só a bolinha mexe (empurre até o topo para correr). Botão "Câmera" alterna 1ª/3ª pessoa; mãos só aparecem em 1ª pessoa.
- Mãos em 1ª pessoa animadas (bater, pegar, comer, nadar, correr, arco, luneta, construir).
- Arco + flecha de pedra + flecha narcótica (narcobagas). Cerca para cercados.
- Sobreviventes conversáveis (legenda + voz TTS), recrutáveis para a sua tribo (siga-me, espere, trabalhe, domar, flechas, itens). Eles domam por nocaute de verdade.
- Um sobrevivente exclusivo (Lúcia) se prepara, doma um dino, faz um cercado e vem te procurar pelo mapa. Botão "Chat" mostra o diário dela.
- Pedra grande não sai com a mão (precisa de machado/picareta). Dinos não entram na água (exceto os que nadam).

## v0.7
- Jogador agora é um personagem masculino (cabelo curto, barba, ombros largos).
- Botão "Chat": pensamentos (roxo), pesquisas (amarelo) e ações da Lúcia. Tudo fica SALVO no jogo e você vê o histórico completo.
- A Lúcia nasce perdida ("Onde eu estou?!"), pesquisa, descobre que está num jogo inspirado em ARK e só então evolui: ferramentas -> armas/armadura -> casa -> arco, doma, cercado -> te procurar.
- Mais de 150 pensamentos diferentes (fome, sede, clima, hora do dia, bioma, atividade, bichos que ela vê, filosofia e mais).

## v0.8
- Mundos nunca se perdem: "Novo jogo" cria um mundo novo SEM apagar os outros. Menu > "Mundos salvos e backups" lista/joga/apaga mundos e restaura backups automáticos (10 por mundo, em user://saves/backups).
- Lúcia (antes Ana): recomeça do zero, pensa MUITO mais (pensamentos gerados + variados) e o Chat registra TUDO: andar, coletar, fabricar, caçar, domar (cada flecha e cada alimentação), cercado, etc. Só os pensamentos dela aparecem.
- Chat: escreva para a Lúcia de qualquer distância ("vem aqui logo!"): ela se apressa, doma um voador (Pteranodonte ou Quetzal) e vem te encontrar. Ela só te procura DEPOIS de domar um voador.
- Corrigido: mini-teleporte em rampas; fibra agora vem do MATO (não de árvores); recolher estrutura exige segurar 2s e devolve o item; mapa mostra só quem é da sua tribo; mãos com dedos e balanço.

## v0.9
- Desempenho: o Godot em modo Compatibilidade NÃO tem "escala 3D", então os presets antigos não faziam nada. Agora o mundo é desenhado numa resolução menor e esticado (preset batata 45% ... alto 90%). Árvores/pedras/arbustos novos têm ~30x menos triângulos que os de blocos.
- Árvores, pedras, arbustos, samambaias e palmeiras em malha suave (estilo cartoon).
- Ferramentas na mão com a orientação certa (lâmina para frente); arco na mão esquerda; tocha acende luz.
- Novos itens: Corda, Tocha, Cantil de água, Narcótico, Carne seca, Bandagem (+ Mapa, Arco, Flechas).
- Argentavis adicionado (voador). Lúcia busca Argentavis/Pteranodonte; o novo NPC Caio busca Quetzal/Argentavis. Só os pensamentos da Lúcia aparecem no Chat.
- Cavernas com salas subterrâneas (entre pela entrada da caverna; portal azul leva de volta) e 10 lugares secretos com tesouros.

## v1.0
- Personalizar HUD: Mochila > Configurações > "Personalizar HUD". Arraste qualquer botão/barra/analógico, escolha e use Menor/Maior, Restaurar, Salvar e sair.
- Trocar itens de lugar: arraste um item para outro slot, ou use "Mover para outro slot" nos detalhes e toque no destino (qualquer slot, inclusive a barra de atalhos).
- Chat: campo de texto e mensagens prontas agora ficam NO TOPO do painel; teclado virtual do Android é aberto explicitamente; pensamentos recentes da Lúcia aparecem num mini-painel na tela.
- Árvores/pedras/arbustos não ficam mais transparentes por dentro; câmera com plano próximo maior; rochas com colisão maior.
- Dinossauros: desviam de obstáculos/água em vez de parar do nada; novo ataque (arma o bote, investe e morde).
- Bots: sobem de nível e gastam pontos de atributo, fogem de agressivos, bebem/caçam/cozinham, fabricam tocha/corda/bandagem/flechas, constroem casas de 4 estilos com quintal cercado e demolem a casa antiga ao mudar de lugar.
- Mapa: nomes das regiões.

## v1.1
- CORREÇÃO DO CHAT: mundos salvos em versões antigas não tinham a Lúcia (por isso o chat ficava vazio e nada do que você escrevia aparecia). Agora ao continuar qualquer mundo antigo a Lúcia (e o Caio) são criados automaticamente e a história deles começa do zero.
- Física a 60 Hz (menos carga no celular).

## v1.2
- Dinossauros, ferramentas e mãos agora são SUAVES (malha arredondada pré-calculada, sem blocos). Arquivos .vsm em assets/voxel.
- Lúcia/Caio/sobreviventes conversam sobre QUALQUER assunto (afeto, piadas, sentimentos, dinos, mundo, jogo, planos...) com respostas variadas que não se repetem; o afeto da Lúcia evolui.

## v1.3
- Dinossauros com olhos, narinas e luz de contorno; malhas suaves refeitas.

## v1.4
- Resolução 3D automática: o jogo baixa/sobe a resolução sozinho para manter ~45 FPS.

## v1.5
- Ícones realistas (das suas imagens de referência) para estruturas, ferramentas, recursos, comida e armaduras.
- Voadores refeitos do zero (Pteranodonte, Quetzal, Argentavis, Tapejara, Dimorphodon): asas largas, bico, crista, olhos.

## v1.6 (tarefa A, parte 1)
- Preenchi a coluna "Como é no ARK" das 48 espécies em `docs/ESPECIES.md` (cor principal, marcas, crista, chifres, formato do corpo). Pendência 1 do quadro: 100%, passou para ✅ CONCLUÍDO.
- Os modelos 3D ainda NÃO foram refeitos (status continua PENDENTE na folha). Próximo passo: pendência 2 (voadores com asas abertas).
- Pendência 2 (voadores): só comecei. Mudei as CORES de quetzal (azul-turquesa com crista vermelha), argentavis (marrom escuro, colar claro), tapejara (crista vermelha) e dimorphodon (verde-azulado) em `scripts/voxel/voxel_species.gd` (nova função `palw`). Depois consegui rodar o Godot 4.3 aqui, refiz os modelos (`bake_voxels` + `bake_smooth`) de quetzal, argentavis, tapejara, dimorphodon e pteranodonte (base `ptera`, agora cinza-marrom como no ARK) e o teste `chk_data` passou. Só não consegui VER o jogo (sem tela), então confira no celular. Pendência 2 sobe para 40%.
- Falta nos voadores: melhorar a FORMA (asas com penas no argentavis, crista maior do pteranodonte, membrana mais fina).
- CONFERE: próxima etapa = terminar a pendência 2 (forma das asas + rebake) e seguir para a 3.
- Cores mais naturais (como no ARK, menos cor de desenho) e modelos refeitos no Godot: rex, raptor, trike, stego, bronto, parasaur, dodo, allosaurus, giganotosaurus, megalosaurus, yutirano, deinonico, baryonyx, acrocantossauro. Conferir no celular. Pendências 3, 4 e 6 em 25% (só cor; a forma ainda falta).
- Animação dos dinos: novos estados `hurt` (leva o golpe: cabeça sobe, corpo treme), `swim` (nada com as patas remando) e `sleep` (respiração lenta, dino parado dorme à noite). Arquivos: `scripts/voxel/voxel_animator.gd` e `scripts/actors/creature.gd`. O teste `smoke_main` passou. Pendência 11 em 25%.
- Interface (adiantei a tarefa H): botão USAR agora aparece sempre, PULAR bem maior (raio 58→86) e os botões viraram retângulos arredondados. Arquivos: `scripts/ui/touch_controls.gd` e `scripts/ui/hud.gd`. Testes `smoke_main` e `test_hud2` passaram. Pendências 79, 80 e 81 em 75% (falta você confirmar no celular).
- Feedback ao bater (pedido esquecido): ao coletar de árvore, pedra ou arbusto aparece um número verde "+N" flutuando no ponto da batida, lascas/folhas voando e o aviso "+9 Madeira" agora fica à ESQUERDA da tela. Arquivos: `scripts/world/world.gd` (`_hit_fx`) e `scripts/ui/hud.gd`. Falta: a árvore balançar. Pendência 69 em 75%.
- Itens novos (tarefa G): sopa de frutas, suco de fruta, ração de dino, ensopado de carne, flecha de fogo, flecha de sílex, machado/picareta/lança de sílex, clava reforçada (10 itens e 10 receitas, com engramas). Agora são 53 itens e 45 receitas. Eles usam o ícone de um item parecido (campo `icon` no `data.gd`) até ganharem ícone próprio, porque gerar ícones precisa de tela. Verifiquei por script que nenhuma receita tem item faltando.

### Níveis gráficos (números reais, v1.6)
| Nível | Resolução | Mato | Distância de visão | Sombras | Partículas | Dinos/bots ativos | Raio de atividade |
|---|---|---|---|---|---|---|---|
| Batata | 45% | nenhum | 60 m | não | não | 10 | 70 m |
| Muito leve | 55% | 20% | 85 m | não | não | 16 | 90 m |
| Leve | 70% | 45% | 115 m | não | sim | 24 | 110 m |
| Médio | 80% | 80% | 165 m | sim | sim | 34 | 140 m |
| Alto | 90% | 100% | 240 m | sim, macias, até 140 m | sim | 46 | 170 m |
- O que é cortado para ficar leve: mato, sombras, partículas, nomes sobre os dinos (Batata) e dinos longe "dormem" fora do raio de atividade. Médio e Alto ganharam brilho suave (glow) e cores mais ricas na v1.6. Confira no celular e me diga como ficou.

## v1.7 (tarefa A, parte 2: voadores)
- Refiz as ASAS dos 5 voadores (`scripts/voxel/smooth_flyer.gd`): agora têm espessura (grossa na frente, fina atrás), dobram para trás depois do pulso e a ponta afina. Pterossauros (pteranodonte, tapejara, dimorphodon) ganharam os ossos dos dedos esticando a membrana. Aves (argentavis, quetzal) ganharam penas ao longo da borda e penas primárias abertas em leque na ponta.
- Cada asa agora tem 2 partes (`wingL/R` e `tipL/R`), então a ponta dobra no pulso ao bater (`scripts/voxel/voxel_animator.gd`, estado `fly`).
- Testei de verdade: montei os 5 voadores numa cena, tirei capturas (de cima e de frente) com o Godot 4.3 e conferi o formato. O `smoke_main` passou. Não testei no celular.
- Ferramentas novas: `tools/shot_flyers.gd` (tira a foto dos voadores; rode com `xvfb-run godot --rendering-driver opengl3 --script res://tools/shot_flyers.gd`) e `tools/chk_flyers.gd` (conta vértices).
- Pernas dos voadores encurtadas e dobradas para trás (antes pareciam pernas de pau); o corpo desceu para os pés tocarem o chão.
- Asas DOBRADAS quando o voador está pousado (abrem ao voar, com transição suave). Conferi com captura: pousados parecem bichos de verdade, com os pés no chão. Arquivo: `scripts/voxel/voxel_animator.gd`. Captura de teste: `tools/shot_fold.gd`.
- Cabeças refeitas seguindo a folha `docs/ESPECIES.md`: pteranodonte com crista longa para trás e papo de pelicano; quetzal com crista grande em leque vermelha; tapejara com crista de vela e garra no pulso; dimorphodon com bico de papagaio e dentes; argentavis com bico em gancho e colar de penas.
- Animação: voando alterna rajadas de bater asa com planeio (asas quase paradas); ao pousar o corpo se inclina para trás e as asas dobram.
- Conferi com capturas do Godot e o `smoke_main` passou. Pendências 2 e 10 chegaram a 100% e foram para ✅ CONCLUÍDO. Falta só você confirmar no celular. Próximo: pendência 3 (carnívoros).

### v1.7 (parte 3: carnívoros)
- Refiz o gerador dos terópodes (`_theropod` em `scripts/voxel/voxel_species.gd`): cabeça 28% maior com focinho e mandíbula mais grossos, peito e corpo mais largos, pescoço mais grosso, coxas e canelas mais grossas, olhos menores. Valeu para as 29 espécies (rex, raptor, carnotauro, alossauro, giganotossauro, spinossauro, utahraptor, dilofossauro, megaraptor, yutirano etc.).
- Regerei os modelos (`bake_voxels` + `bake_smooth`) das 29 espécies nas 3 versões (normal, `_h`, `_p`): 148 arquivos em `assets/voxel`.
- Conferi com capturas do Godot (`tools/shot_dinos.gd`): ficaram mais fortes e nenhum quebrou. Ainda NÃO estão iguais ao ARK: faltam marcas de pele, penas e crista melhores e eu não comparei com as fotos do PDF. Pendência 3 em 50%.
- Ferramentas novas: `tools/shot_dinos.gd` (foto de qualquer espécie) e `tools/list_thero.gd` (lista os terópodes).

## v1.8 (tarefa A, Claude do celular)
- Cabeça dos terópodes (rex, allo, giga...) mais alta e funda, focinho menos de jacaré (`_theropod` em `voxel_species.gd`).
- Olhos de TODAS as espécies ~40% menores e mais no alto da cabeça (`add_eyes` em `voxel_smooth.gd`); rebakeei os 134 `.vsm`.
- Conferi com fotos usando `tools/shot_dinos.gd` (precisa de `xvfb-run`). O que ainda falta no rex: postura mais alta e braços.
- Pendência 3 FECHADA (100%): rex agora com pernas mais longas (`lg` 1.18), cabeça 22% maior e braços menores; olhos ainda menores em todos os dinos. Próxima etapa: pendência 4 (herbívoros).
- Pendência 4 FECHADA (100%): trike com folho grosso; stego com placas grandes e separadas; parassauro com crista longa e pescoço mais grosso; olhos dos quadrúpedes ~45% menores e proporcionais ao crânio quando há folho. Todos os `.vxm`/`.vsm` rebakeados. Próxima etapa: pendência 5 (dinos pequenos e restantes).
- Pendência 5 FECHADA: recolori troodon (cinza-marrom), oviraptor (marrom e laranja), kentrosaurus (marrom-oliva) e amargasaurus (ocre); os pequenos já tinham forma e olhos corrigidos. Próxima: pendência 6 (marcas, penas, cristas) e 7 (dentes).

### v1.7 (voadores, 2ª rodada: pedido do usuário "mais corpo e penas")
- Voadores estavam finos demais. Agora: corpo bem mais grosso (argentavis e quetzal os maiores), pescoço grosso, asas mais largas, coxas mais fortes.
- Argentavis: corpo cheio de penas (5 fileiras no dorso e flancos), "calças" de penas nas pernas, cauda em leque com 11 penas e 15+11 penas por asa. Quetzal também ganhou plumagem. O pteranodonte continua fino como no ARK, só com corpo e asa um pouco maiores.

### v1.7 (pendências 100 e 101: comparação com as 71 fotos)
- Olhei as 71 fotos e escrevi `docs/COMPARACAO_FOTOS.md`: quem aparece em cada foto, o que já existe no jogo, a lista do que NÃO existe (pendência 101, 100%) e as diferenças de 18 espécies que conferi com capturas (pendência 100, 50%).
- Resultado: o jogo só tem os 48 dinos; faltam wyverns, golems, grifo, mamíferos, aquáticos e insetos. Dos que existem, os mais longe do ARK são: rex e giganotossauro (cabeça), terizinossauro (garras), raptor/yutirano (sem penas), parassauro (crista) e dodô (tamanho e cauda).
- Cuidado entre IAs: busquei os arquivos mais novos antes de mexer; um envio meu anterior sobrescreveu por engano arquivos do v1.8 e eu restaurei logo depois (commit "Restaura arquivos do v1.8").

### v1.7 (pendência 102: voadores comparados de verdade com as fotos 45 a 48)
- Eu só tinha engordado os voadores, sem comparar. Comparei com as fotos e corrigi: o QUETZAL do ARK é um pterossauro (pescoço e bico longos, cabeça clara, dorso verde-oliva, membrana rosada), não uma ave de penas; refiz como pterossauro. Pteranodonte com membrana rosada. Argentavis cinza com penas brancas nas pontas e cabeça rosada. Tapejara com cabeça marrom-escura, asas laranja e crista de vela alta e pontuda (triângulo).
- Ossos do braço mais finos nas asas.
- Ainda diferente das fotos: as asas são placas lisas (no ARK a membrana mostra os dedos e ondula entre eles), a cabeça do argentavis e o formato do bico do tapejara. Não está igual ao ARK; só mais perto.
- Ferramenta nova: `tools/shot_flyer1.gd` (foto de um voador em qualquer ângulo, para comparar com a foto: `-- /tmp/x.png especie yaw pitch`).

### v1.7 (pendência 103: criaturas das fotos, 1ª leva)
- Asa dos pterossauros refeita: 4 dedos de osso saindo do pulso e a membrana esticada em cada dedo e afundando entre eles (fotos 46 e 48).
- Criei 6 voadores novos no gerador `smooth_flyer.gd` e na tabela `scripts/core/data.gd`: `wyvern_fire`, `wyvern_ice`, `wyvern_crystal` (cores das fotos 9, 10, 13, 14, 15, 70), `griffin` (foto 12), `fjordhawk` (foto 19) e `vampire_bat` (foto 17). Cristas novas: `horns` (chifres) e `ears` (orelhas). Os testes `smoke_main` e `test_all` passaram.
- HONESTO: ainda é a 1ª versão e NÃO se parece com as fotos. As wyverns têm as cores certas mas ainda não têm a cabeça grande de dragão, o pescoço grosso nem a cauda com ponta; o grifo não tem o corpo de leão atrás. Pendência 103 em 25%: faltam essas formas e ~40 criaturas (golems, mamíferos, répteis, aquáticos, inseto).

## v1.9 (modelos 3D prontos do usuário; quadro da tarefa A reescrito)
- O usuário mandou 67 modelos `.glb` de dinos. Copiei para `assets/modelos/<id do jogo>.glb` (nomes parecidos viraram nomes do jogo; tabela em `docs/MODELOS_3D.md`). Ignorei 3 repetidos; o `model.glb` sem nome ficou como `sem_nome`.
- Os modelos são bonitos e têm textura, mas NÃO têm ossos, animação nem colisão. O alossauro veio com uma base redonda. Ainda não conferi para onde todos olham.
- Apaguei as pendências de CRIAR dinos (6, 7, 8, 9, 11, 12, 100, 102, 103; as antigas animações de bloco ficam sem uso) e criei 104 a 114: ligar modelos, ossos, colisões, animações, comportamento realista (bater a cabeça na casa e ficar tonto), cores novas, voadores, aquáticos, cadastro das criaturas novas e versões leves. As instruções estão em "O QUE FAZER NA TAREFA A".
- Ainda NÃO está ligado no jogo: o jogo continua usando os dinos antigos até a pendência 104.
- Ferramentas: `tools/glb_audit.gd` e `tools/glb_orient.gd`.

## v2.0 (tarefa A, passo 1: pendência 104)
- Novo `scripts/voxel/glb_model.gd` (`GlbModel`): `build(id, length, sombras)` carrega `assets/modelos/<id>.glb`, descobre sozinho para onde a cabeça aponta (pontos mais altos), gira para -Z, põe os pés em y=0 e escala pelo comprimento da espécie. Tabela `YAW_FIX` para corrigir a mão (hoje só `stegosaurus` = 180°).
- `creature.gd`: usa o modelo novo se existir; senão usa o antigo. Movimento provisório do corpo inteiro (balanço ao andar, respirar, bote) até haver ossos (pendência 105).
- Ferramenta `tools/shot_glb.gd`: foto de lado dos modelos já ligados (cabeça à direita). Conferidos: stegosaurus, triceratops, utahraptor, yutyrannus, tarbosaurus, titanosaur, terror_bird, therizinosaur, wyvern_ice.
- DICA: importar os 67 modelos no Godot leva ~5 min por rodada (`godot --headless --path . --import`, repetir até terminar; na minha máquina cada rodada importa uns 16). Só 16 estavam importados quando conferi.
- CONFERE: próxima etapa = terminar de conferir a orientação dos 51 modelos restantes (preencher `YAW_FIX`), cortar a base do alossauro, depois pendência 105 (ossos).
- Pendência 104 FECHADA (100%): orientação conferida em fotos para os 67 (corrigi stegosaurus, spinosaurus e tylosaurus com 180°); base do alossauro cortada por `CUT_BASE`; o carregador também funciona sem importar (lê o .glb direto no editor), útil porque importar os 67 no Godot travou em 16 na minha máquina. Se algum dino aparecer de costas no celular, some o ângulo em `YAW_FIX` (`scripts/voxel/glb_model.gd`).
- CONFERE: próxima etapa = pendência 105 (ossos com os mesmos nomes em todos os modelos).

## v2.0 (limpeza: projeto mais leve para abrir no Godot)
- Problema: o projeto passava de 600 MB e o Godot demorava demais (ou não abria) porque tentava importar tudo.
- Solução: criei a pasta `_guardado/` com um `.gdignore` (o Godot ignora). Moveu para lá, SEM apagar: `assets/textures` (157 MB, ainda não usadas no jogo), 38 modelos `.glb` de criaturas que ainda não existem no `data.gd` (94 MB) e o `PrimalSurvival_v1.5.zip` (19 MB). Também pus `docs/.gdignore` (fotos de referência, 85 MB). Veja `_guardado/LEIA-ME.md` para trazer de volta.
- Ficou para o Godot importar só ~180 MB (modelos usados 67 MB, personagens 62 MB, voxels 46 MB). O teste `smoke_main` continua passando.
- Quem for ligar uma criatura nova (pendência 113) ou textura nova (pendência 35): traga SÓ aquele arquivo de volta de `_guardado/`.
- AVISO sobre o tamanho do repositório: a pasta `.git` tem ~528 MB por causa do histórico (cada rebake dos `.vxm/.vsm` guardou uma cópia nova). Isso só pesa ao baixar o repositório pela primeira vez; limpar exige reescrever o histórico e precisa de autorização do dono.
- Obs. de outro trabalho: o gerador automático de ossos (pendência 105) ainda NÃO foi enviado; falta gerar os arquivos de ossos prontos para o jogo não calcular na hora.

## v2.2 (tarefa A, pendência 109: bater a cabeça)
- `creature.gd`: novo estado `S.STUN`. Em `_walk_to`, quando o dino corre (CHASE/FLEE, velocidade > 2,2) um raio curto na frente do peito (`_hit_wall`) detecta construções (`world.gd` marca o corpo das estruturas com `set_meta("struct", true)`). Se bater: quica um pouco para trás, toma um susto (animação de dano), avisa "X bateu a cabeça na parede!" e fica tonto de 3 a 5 s (cabeça baixa, balançando e olhando para os lados), vulnerável. Depois volta a perseguir (se o jogador estiver perto) ou fica parado. Tempo de espera de 6 s antes de poder bater de novo.
- Árvores e pedras NÃO deixam tonto (só construções), para não travar dinos na floresta.
- Teste `smoke_main` passou, mas não vi o tombo acontecendo no jogo: confira perto de uma casa.
- CONFERE: próxima etapa = pendência 106 (colisões: dino grande não atravessa casa/árvore) e o resto da 109.
- Aviso: `scripts/voxel/glb_rig.gd` e `rig_data.gd` (esqueleto automático) ficaram só no meu ambiente, não enviados (a outra sessão fez a animação por vértices, que dispensa ossos por enquanto).
- v2.2 (colisões, pendência 106): dinos contornam construções (corpo com `meta struct`), árvores e pedras (`meta solid`, em `resource_field.gd`). Teste `tests/test_bonk.tscn` passa. Falta o jogador não atravessar o dino.
- v2.2 (pendência 109): derrapar ao frear forte (`skid_t`) e olhar em volta quando parado (`_look_to`), em `creature.gd`.

## v2.4 (tarefa B, Claude do celular): personagens de verdade
- Novo `scripts/actors/glb_human.gd` (`GlbHuman`): monta o humano do pacote CC0 (corpo com esqueleto de 65 ossos, olhos, sobrancelhas) + cabelo e barba (do `cabelos_presos_na_cabeca`) + roupas feitas copiando o corpo "inflado" só na região da camisa, calça e botas (acompanham a animação). `build_or_old(variante, sombras)` usa o novo e, se faltar arquivo, o boneco antigo. Variante 0 = jogador, 1 = Lúcia, 2 = Caio; `variant_for(nome, id)` escolhe a aparência dos outros pelo nome.
- Novo `glb_human_sync.gd`: traduz os pivôs da animação antiga (hips/torso/head/arm/fore/leg/shin) para os ossos, então jogador, bots e menu continuam funcionando sem mexer nas animações. Os braços do modelo vêm abertos (pose em T); `ARM_DROP` os põe ao lado do corpo.
- Ligado em `player.gd` (corpo e ferramenta na mão), `bot_manager.gd` (bots e ferramenta) e `hud.gd` (boneco do menu/perfil).
- Ferramentas: `GlbHuman.hold` prende no osso da mão; ângulos em `HAND_POSE`.
- Fotos de teste: `tools/shot_human.gd` (8 pessoas) e `tools/shot_hand.gd` (ferramenta na mão).
- FALTA (tarefa B): mãos e braços em 1ª pessoa (22), escolha de pele no menu (18), animações próprias (19, 20, 21), armaduras (17).

## v2.5 (celular): só dinos realistas, mãos novas, começar sem roupa
- **Só dinos com modelo 3D realista (.glb) nascem no mundo** (`world.gd`, tabela de nascimento): 55 espécies. Ficaram FORA (sem .glb): dodo, archaeopteryx, pegomastax, oviraptor, gallimimus, pachy, kentrosaurus, megalosaurus, velonasaur, morellatops, amargasaurus, argentavis, gigantoraptor, dreadnoughtus, concavenator, cryolophosaurus, megaraptor, acrocanthosaurus, quetzal, dimorphodon, wyvern_fire, wyvern_crystal, griffin, fjordhawk, vampire_bat. Para voltar um deles: coloque o `.glb` em `assets/modelos/<id>.glb`.
- Voadores com .glb (pteranodon, tapejara...) agora usam o modelo realista; alfa/tek usam o modelo do dino base (`base_id` no `data.gd`) com o tamanho aumentado.
- Dinos iniciais da praia agora são parassauros (o dodô saiu). Bots voam de pteranodo/tapejara.
- Mais bichos: `ZONE_CAP` subiu ~35%.
- **Mãos em 1ª pessoa novas**: `GlbHuman.build_fp` (braços, manga, mão e dedos do mesmo corpo). O `fp_arms` de massinha só é usado se faltar arquivo.
- **Começa sem roupa** (homem de cueca, mulher de top e calcinha); camisa/calça/botas aparecem ao equipar armadura. Pronto para as roupas fabricáveis.
- Ferramentas de foto: `tools/shot_fp.gd` (mãos 1ª pessoa), `tools/shot_human.gd`.
- v2.5 (animação do corpo): respiração parada, dedos que se mexem e fecham no cabo da ferramenta, tronco inclinado, quadril e braços balançando mais ao andar (foto lateral conferida).
- v2.5 (efeitos): o dilofossauro agora cospe uma BOLA DE VENENO verde brilhante com rastro e respingo (`_spit_fx` em `world.gd`); o efeito de visão turva só entra quando ela acerta.

## v2.7 (Claude do chat do GitHub): olhar só com a cabeça
- O dino que vê o jogador (alerta ou ameaça) e o que olha em volta parado **agora vira só a cabeça e o pescoço**, não o corpo inteiro. Feito no shader (`glb_anim.gd`, uniform `look`): a parte da frente do modelo gira em torno do pescoço; pernas ficam de fora. Em sauropodes o pescoço inteiro se dobra, no mamute a tromba acompanha.
- O corpo só gira devagar quando o jogador está a mais de ~54 graus para o lado (`_look_head` em `creature.gd`).
- Foto das poses: `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shot_anim.gd -- /tmp/a.png rex thero 12 look`.

## v2.6 (celular): texturas do chão, botões, começo seguro
- **Texturas no chão** (`terrain.gd`, `SHADER_TEX`): grama, terra, pedra e neve (ambientCG reduzidas para 512 px, ~370 KB no total) misturadas pela cor do bioma e pela inclinação. Só em Leve/Médio/Alto; Batata e Muito leve mantêm o chão simples. Se a textura ainda não foi importada, o jogo lê o arquivo direto.
- **Botões**: `touch_controls.gd` reorganizado: Atacar (canto direito), Pular e Usar acima, Agachar/Munição mais acima. A barra de itens fica livre (antes o Pular cobria os slots 5 e 6).
- **Mãos 1ª pessoa** um pouco menores (escala 0,8).
- **Começo seguro**: nada com poder > 1 nasce a menos de 100 m da praia de partida e alfas/tek só a mais de 220 m (numa captura do jogo um Alfa Velociraptor matou o jogador logo no início).
- Nova `tools/shot_game.tscn`: tira foto do jogo de verdade (`xvfb-run godot --rendering-driver opengl3 res://tools/shot_game.tscn -- /tmp/foto.png alto 90`).

## v2.8 (celular): postura natural
- O usuário mandou capturas do celular: personagem parado "super ereto", UI feia, jogo "nada parecido" com o ARK, botão da mochila (canto superior esquerdo) VAZIO no celular. Anotei como pendências de UI/visual para a próxima IA.
- Postura de pé em `glb_human_sync.gd`: joelhos e cotovelos dobrados, braços soltos, peso trocando de perna devagar, quadril um pouco mais baixo. Conferido em foto de lado (`tools/shot_human.gd`).
- PENDENTE (visto nas capturas): (1) botão da mochila sem ícone no celular; (2) tela de inventário simples demais (refazer como no ARK: abas Inventário e Craftar, lista de craftings com nível); (3) à noite o mundo fica azul-escuro demais e sem luz; (4) árvores/vegetação ainda de blocos e sem textura.
- v2.8: o usuário disse que as mãos em 1ª pessoa NÃO aparecem no celular (aparecem na minha captura de teste). Suspeita: o celular corta a malha com pele por achar que está fora da tela (a caixa da malha é a da pose em T). Coloquei `custom_aabb` gigante e `extra_cull_margin` 16 em `GlbHuman.build_fp`. SE AINDA SUMIR: pedir captura da tela em 1ª pessoa e checar `player.gd` `_fp_update` / `fp_rig`.

## v2.9 (celular): sem nomes, sem encarar, mundo antigo limpo
- **Sem nome em cima dos dinos selvagens** (`creature.gd`, `_ensure_label`): só os domados mostram nome e nível. Reconhecer de longe pelo corpo/luneta.
- **Dino selvagem não fica te olhando** (`_look_head`): só os domados e quem está ameaçando viram a cabeça para o jogador; o corpo só gira se o alvo passar de ~75° (antes 55°) e devagar.
- **Mundo salvo antigo**: ao carregar, bichos selvagens de espécies sem modelo .glb são removidos (os domados ficam). Era por isso que ainda apareciam dodô, quetzal e paquicefalossauro em saves antigos.
- **Teste novo** `tests/test_lucia.tscn`: confirma que a Lúcia sai do lugar sozinha num mundo novo (andou ~44 m em 15 s). Se no save do usuário ela trava, o problema é do SAVE ou do terreno onde ela está (olhar `stuck`, `goal`).
- NÃO feito nesta versão (pedidos do usuário ainda abertos): selas encaixadas em cada dino, animações de morder/correr dos dinos, árvore que racha, cai e some, mapa com 4 ilhas e zonas bloqueadas em amarelo, ilha central da Indominus, Lúcia domar tudo / boleadeira, cadastrar os 17 modelos de `_guardado/modelos_sem_especie`, animações do corpo humano com cotovelo/joelho/costas (correr).
- v2.9 (corrida): ao correr o personagem dobra cotovelos (até ~90°) e joelhos (perna de trás), inclina o tronco para frente e gira as costas contra o passo (`glb_human_sync.gd`, variável `run`). Foto lateral conferida (`tools/shot_human.gd -- saida.png 90 8.0`). Os dinos ainda têm a animação antiga de pernas (pendência 105 a 108).
- v2.10: cotovelo do corpo novo agora DOBRA de verdade (antes eu girava no eixo errado e só torcia o antebraço). Dobradiça no eixo vertical do modelo em T, em `glb_human_sync.gd` (modo `elbow`). Conferido em foto de corrida.

## v3.2 (Claude do chat do GitHub: limpeza do quadro, selas, bichos de água)
- Revisei o quadro inteiro: marquei como feitas (✅) as que já estavam resolvidas e subi a % das que as outras IAs fizeram (v2.4 a v2.10). Itens do mapa (C) NÃO foram mexidos: outra IA cuida das 4 ilhas.
- **Selas:** 32 selas, uma para cada bicho montável, cada uma com receita, engrama, ícone e visual próprios; só encaixam no bicho certo; gigantes (10 m+) ganham plataforma com grade. O código mede o lombo de cada modelo (`GlbModel.saddle_fit`).
- **Água:** 10 bichos de água (`ichthyosaurus`, `plesiosaurus`, `elasmosaurus`, `helicoprion`, `kronosaurus`, `liopleurodon`, `basilosaurus`, `shonisaurus`, `tylosaurus`, `mosasaurus`) nascem em água funda (zona `MAR`, até 18 por mundo), nadam com a animação de nado e NÃO saem da água. Teste: `tests/test_water`.
- Modelos que estavam em `_guardado/modelos_sem_especie` foram para `assets/modelos` e entraram no jogo: rinoceronte lanoso, pterodáctilo, meganeura, wyvern de veneno e de luz.
- Ícones: 53 ícones de item e 32 de sela feitos por nós (`tools/make_icons.gd`). Teste de dinos feios: `tests/test_legacy`.
- Ferramentas novas: `tools/shot_game.gd` (foto do jogo rodando), `tools/shot_saddles.gd`, `tests/test_water`, `tests/test_legacy`.
- Ainda NÃO feito (maiores): árvore marcar/cair/sumir (152), mansões e doma da Lúcia/Caio (154, 155), 4 ilhas (outra IA), crash/otimização (outra IA), cores novas dos dinos (110), ossos nos modelos (105), animações de combate (108, 149).

## v2.8 e v3.1 (Claude do chat do GitHub): memória e imagem
- **Crash no celular (memória):** os modelos .glb dos dinos tinham 3 texturas de 2048x2048 cada (67 MB por dino, 3,3 GB se todos carregassem). Reduzi para cor 1024, normal 512 e rugosidade 256 (`tools/shrink_glb.py`): 121 MB viraram 44 MB de arquivos e a memória de textura caiu uns 12 vezes. Visual conferido por foto (`tools/shot_all.gd`): continua bom.
- **Modo Alto sem textura:** o jogo só liga as texturas do chão se existirem as 4 (grama, terra, pedra e neve) e **faltava `terra.jpg`**, então todos os modos ficavam sem. Criei `assets/texturas_chao/terra.jpg` (ambientCG Ground053, mesma cor que o shader espera).
- **Imagem borrada:** o mundo é desenhado numa resolução menor e esticado. Agora existe um **filtro de nitidez** (em `scripts/main.gd`) que age quando a imagem é esticada, e o modo **Alto roda em resolução total**, Médio 0,9. O ajuste automático continua baixando se o FPS cair.

## v3.2 (Claude do chat do GitHub): wyvern de luz leve
- A **Wyvern de Luz** tinha **400 mil triângulos** (13 MB): sozinha já derrubava o celular. Reduzi para **20 mil** mantendo a textura (`assets/modelos/wyvern_light.glb`, 0,8 MB). Os outros 64 modelos têm cerca de 20 mil cada.
- Conferido por foto: a cabeça fica para a frente e a textura está certa.

## v3.3 (tarefa D: gráficos, texturas e memória)
- **Memória (pendência 142):** (junto com o v2.8 de outro Claude, que já tinha diminuído as imagens dos .glb; aqui o importador também limita e comprime.)
- **Memória, detalhe:** as ~160 texturas dos dinos e dos personagens eram 2048x2048 sem compressão. Agora a cor é 1024 e a normal é 512, com compressão de celular (ETC2/ASTC). Isso corta a memória de vídeo para uma fração. Ao abrir o projeto o Godot reimporta tudo uma vez (demora alguns minutos).
- **Opções de gráficos (143):** controles de Resolução do jogo, Distância de visão e Nitidez, mais a caixa "Resolução automática". O Alto agora roda em resolução cheia com MSAA 2x e um filtro de nitidez leve; Batata e Muito leve ficam sem MSAA.
- **Texturas nos objetos (35, 123):** árvores, pedras e arbustos usam casca, rocha e folhas (ambientCG, 512 px) por um shader que usa só 1 leitura de textura por pixel. Só em Leve, Médio e Alto.
- **Batata (36):** o chão agora tem textura (grama e pedra) com um shader leve.
- **Água (39):** no Alto usa o shader estilizado (profundidade, espuma na beira, ondinhas). Usa a textura de profundidade, que custa mais no celular: por isso só no Alto.
- **Testes:** projeto abre e roda o teste completo no Godot 4.3 sem erro de script; fotos com `tools/shot_game.tscn` e `tools/shot_props.tscn` (novo). A velocidade medida (12 a 23 FPS) é do render por software do servidor, NÃO do celular.
- **Não feito:** 144 (outra IA), 41 e 40 (verificar ver-através e limite de objetos), medir FPS e memória no celular.

## v3.4 (interface, a pedido do usuário)
- **USAR com o mapa (126):** segurando o mapa, USAR agora sempre abre o mapa, mesmo com árvore, pedra ou água na frente.
- **Craftar (127):** a lista rola com o dedo (mesmo arrastando por cima dos botões) e não volta ao topo quando você escolhe uma receita (era por isso que "não descia"). Abas: Meu inventário, Craftar, Perfil e Configurações. Cada receita mostra o nível que libera; os ingredientes mostram quanto você tem.
- **Botão PULAR (128):** maior e com cantos bem mais arredondados (não parece mais quadrado).
- **Pele (18):** no Perfil há "Pele clara" e "Pele escura" (muda ao entrar de novo no mundo).
- **Teste:** `smoke_main` e `test_ui` passaram no Godot 4.3; foto da aba Craftar com `tools/shot_game.tscn -- saida.png medio 0 0 craft`.
- **Não feito:** abas em dois níveis (Inventário > Meu inventário / Craftar): ficaram em linha única, com a mesma navegação; Perfil continua como aba.

## v3.5 (interface)
- **Avisos grandes (85):** subir de nível e domar um bicho mostram um aviso grande no centro de cima, no estilo do ARK.
- **Craftar (88):** botões de categoria (Todos, ferramenta, arma, comida, consumível...) filtram a lista de receitas.
- **Conferência:** pendências 119, 121, 134, 135, 136 e 153 (personagem do pacote, mãos novas, roupa íntima ao começar, dobrar cotovelo/joelho) já foram feitas nas versões v2.4, v2.5 e v2.9 conforme este README, mas continuam com 0% no quadro por serem pedidos repetidos do usuário. Não mexi nelas: dependem do usuário confirmar no celular.
- **Teste:** `test_ui` passou; foto do aviso com `tools/shot_game.tscn -- saida.png medio 0 0 big`.

## v3.6 (animações de combate dos dinos, pedido do usuário)
- **Quatro golpes diferentes** no shader dos dinos (`glb_anim.gd`), cada um com preparo, golpe rápido e volta:
  - **Mordida** (carnívoros e o resto): a cabeça sobe e recua, depois avança e desce com uma sacudida, e o corpo se joga um pouco para frente.
  - **Chicote de cauda** (estegossauro, anquilossauro, nodossauro...): a cauda recua para um lado e varre para o outro.
  - **Cabeçada** (tricerátops, centrossauro, einiosauro, kosmocerátops, paquirrinossauro): a frente do corpo abaixa e investe.
  - **Pisão** (braquiossauro, brontossauro, diplodoco, titanossauro, mamute, paraceratério, preguiças...): levanta as patas da frente e bate no chão.
- **Rugido:** a cabeça sobe e recua e o corpo treme (antes era a mesma pose do ataque).
- O `creature.gd` manda o tempo do ataque para o shader (`glb_atk`).
- **Teste:** `smoke_main` passou. Foto das poses com `tools/shot_combat.tscn` (4 espécies em parado, preparo, golpe e rugido). O chicote de cauda é lateral, então não aparece na foto de lado.
- **Falta:** ver no celular, afinar a força por espécie e animar a boca abrindo (os modelos não têm mandíbula separada).

## v3.7 (animação de correr dos dinos)
- **Correr (149):** no shader dos dinos (`glb_anim.gd`), ao correr a passada fica bem mais longa, os pés levantam mais, o corpo quica a cada passo, a frente abaixa um pouco, a cauda estica para trás e a cabeça vai para frente. Andar continua igual.
- **Cores (110):** conferi que o sorteio de 7 cores (com albino e dourado raros) já existia; só corrigi o quadro.
- **Foto:** `tools/shot_combat.tscn` agora mostra raptor, rex, tricerátops e smilodon correndo em duas fases da passada, atacando e rugindo.
- **Falta:** ver no celular; correr na água (150) e mais dinos no mapa (133) ficaram para depois.


## v3.8 (derrubar árvore)
- `resource_field.gd`: `shake`, `thin_to`, `fell` (tronco deitado vira só 1 malha temporária, sem sombra, some em ~25 s).
- `world.gd::_harvest`: chama os efeitos quando o alvo é árvore. Pendências 69 e 152: 100%.

## v4.0 (celular): MUNDO COM 4 ILHAS (tarefa C, parte 1)
- **Novo mundo de ~2920 m** (`CHUNKS` 25 → 73): The Island (noroeste), Fjordur (nordeste), Valguero (sudoeste), Ragnarok (sudeste) separadas por oceano, e uma **ilha central** (futura ilha da Indominus) no meio. Spawn na praia ao sul da The Island.
- **Como foi feito**: `tools/map_ref/make_map.py` lê as imagens de referência (The Island = pergaminho `the_island_pergaminho.png`; as outras três = `composite_4_mapas.png`), separa mar/terra e biomas por cor (`classify.py`, `classify118.py`), cria relevo, zonas, cavernas e vulcões, e grava `island_base.raw` + `assets/map/minimap.png`. Depois `godot --headless --path . --script res://tools/bake_world.gd -- island_base.raw` gera árvores/pedras e grava `assets/map/island.bin` (formato novo ISL2: já traz os vértices suavizados, abre rápido).
- **Mais leve**: o minimapa vem pronto em PNG (antes o HUD montava 250 mil pixels; seria 2 milhões); os vértices do terreno vêm assados (antes eram calculados na abertura); só ~55% das árvores nascem.
- `ZONES` (círculos de nascimento e cavernas) agora são gerados do mapa (`world_gen.gd`).
- **Falta (tarefa C)**: nomes e formato das ilhas no mapa com zonas ainda não desbloqueadas em amarelo; rios/lagos mais fiéis; relevo mais parecido com cada ilha; Fjordur/Valguero/Ragnarok mais detalhados; textura própria por bioma; barcos para atravessar o oceano.

## v3.9 (pernas mais lentas)
- Passada dos dinos GLB na metade da velocidade (creature.gd), menos "pernas rápidas".


## v4.1 (animações mais vivas)
- Respiração, peito que infla, corpo balançando de lado a lado ao andar, quique leve, cauda com balanço maior, cabeça com mais movimento (glb_anim.gd).


## v4.2 (ataques completos)
- Ataque dos dinos agora dura 1,6 s: prepara (recua, levanta a cabeça), investe de forma suave, acerta no meio e volta devagar. Sem "teleporte". Dano sai só no momento do golpe (0,96 s).


## v4.3 (predador na beira da água)
- Se o jogador está nadando, dinos de terra (que não nadam) param na margem virados para ele e desistem após ~9 s. Pendência 150: 100%.


## v4.4 (mais dinos)
- `ZONE_CAP` subiu ~50% em todos os biomas (a variedade vem da tabela de espécies por zona). Pendência 133: 100%. Se o celular ficar pesado, baixe os números em `world.gd`.


## v4.5 (montar e tomar dano)
- Montar/desmontar: dino se abaixa e levanta (`mount_t`). Tomar dano: recuo e cabeça para cima no shader. Pendências 108 e 149: 100%.


## v4.6 (Claude E + H + G)
- **H:** `scripts/ui/hud_ext.gd` (novo): linha de ícones (Mapa, Tribo, Emotes, Opções), roda de 8 emotes, tela Tribo. Inventário com busca, filtros por categoria e "Soltar tudo do filtro" (`hud.gd`).
- **E:** `bot_manager.gd`: bots reagem a emotes; mansões (Caio e nível 12+); cozinha (`_cook_step`); atributos por personalidade; comandos de longe (`_remote_cmd`: construir casa/mansão, pegar recurso, esperar, seguir, falar com o Caio pelo nome); respostas livres (`_answer_open`: hora, contas, por quê, como faz).
- **G:** `data.gd`: era do metal (minério vem das rochas, lingote na fogueira; machado, picareta, espada, lança, flecha, 4 peças de armadura e poção de cura, tudo na bancada, com engramas).
- **Testes:** `tests/test_ext.tscn` (OK) e `test_all.tscn` (OK). `test_hud2` já falhava em 6 checagens de toque antes (headless).
- **Falta:** conferir tudo no celular; painel da estrutura, tela Engramas separada, reprodução, itens prioridade 2.

- v4.1 (mapa): tela do mapa mostra o nome de cada ilha; ilhas NÃO visitadas aparecem só com o formato em amarelo (`assets/map/mapa_trancado.png`); ao chegar perto de uma ilha ela é descoberta ("Nova ilha descoberta") e fica salva no jogo (`unlocked_islands`, chave `isl`). Rótulos de zona só nas ilhas descobertas e só as principais.
- v4.1: corrigido erro "Invalid array format" nas roupas/braços do personagem (superfície sem triângulos).
- v4.2: testes novos `tests/test_load_time.tscn` (abrir o mundo de 4 ilhas leva ~3,7 s no PC, sem travar) e `tools/shot_game.tscn` aceita teletransporte (`-- saida.png qualidade yaw 0 mapa|jogo X Z`) para tirar foto de qualquer ilha. Conferido por foto: spawn na praia da The Island, tela do mapa com ilhas amarelas, interior da Ragnarok.


## v4.6 (mais dinos Tek)
- Tek agora tem 7 espécies: rex, raptor, giganotossauro, carnotauro, estegossauro, tricerátops e espinossauro (data.gd), só na Caverna Tek.


## v4.7 (planar)
- Voadores alternam batida de asa e planeio de asas abertas (`glb_anim.gd`). Pendências 111, 145, 146, 107: 100%.


## v4.8 (farejar e fugir em grupo)
- Dino selvagem parado fareja o chão a cada 9–20 s; quando um foge, os da mesma espécie por perto (30 m) fogem junto. Pendência 109: 100%.


## v4.9 (Tek: 17 espécies)
- Tek ampliado para 17: + anquilossauro, terizinossauro, alossauro, carcarodontossauro, utahraptor, quetzal, pteranodon, argentavis, mamute, smilodon.


## v5.0 (sem dino de massinha)
- `GlbModel.GLB_ALIAS`: as 25 espécies sem .glb próprio usam o modelo realista parecido (ex.: kentrossauro→estegossauro). Nenhum dino de blocos aparece mais.
- Construções (parede, porta, bancada...) usam o material texturizado de madeira/pedra.
- Achado em `_guardado/modelos_sem_especie/`: `ninho_ovos.glb` e `sem_nome.glb` ainda sem uso (ninho serve para a reprodução, pendência 73).


## v5.1 (USAR sempre visível)
- `touch_controls.gd`: USAR nunca some, só fica apagado sem alvo. Pendências 79, 80, 81: 100%.


## v5.2 (HUD sem sobreposição)
- Os ícones Mapa/Grupo/Emotes/Opções cobriam o painel de status; o painel desceu (y=200) e o aviso da Lúcia também. Conferido em captura. Pendências 82 e 83: 100%.


## v5.3 (progresso)
- Progresso geral recalculado: ~61% (itens concluídos valem 100%, abertos valem a própria %).


## v5.4 (catálogo grande + estamina)
- Itens: de 113 para **214**, receitas 191, todos com NÍVEL para liberar e custo de engrama. Novos: recursos (pele, quitina, obsidiana, enxofre, polímero, eletrônicos...), sopas/rações/antiveneno/estimulante, armas (faca, machado de guerra, maça, besta, pistola, rifle), ferramentas (foice, martelo, lanterna, binóculos, ouro), munição (virote, bala, flecha de ouro/veneno), armaduras de tecido/pele/quitina/ghillie/ouro (+20 peças) e construções em PEDRA, METAL e OURO (fundação, parede, porta, teto, cerca) + baús e cama de couro.
- Aba Craftar: os engramas que ainda não aprendeu aparecem com o nível, e os filtros de categoria valem para eles também.
- Estamina rebalanceada: correr gasta 5,5/s (antes 14), nadar 2, pular 4, ataque 2–3, recarga 18/s (antes 11).
- Os ícones de ação (Mapa, Grupo, Emotes, Opções) somem quando uma tela está aberta.
- Os modelos 3D/ícones próprios ainda não existem para os itens novos: usam o ícone de um item parecido.


## v6.0 (Claude G: catálogo funcional, 214 → 434 itens)
- **Novo arquivo `scripts/core/data_ext.gd`** (chamado no fim de `Data._build_catalog`): separa o catálogo novo do `data.gd`.
- **Itens antigos agora funcionam:** antes pele, quitina, queratina, enxofre, sal, obsidiana, ouro, petróleo, pérola e lingote de ouro NÃO existiam em lugar nenhum (armaduras e armas que pediam isso eram impossíveis). Agora vêm das rochas (sal, enxofre, obsidiana, ouro, petróleo, pérola), das árvores (seiva) e dos bichos (pele, queratina, quitina). Lingote de ouro ganhou receita.
- **Munição certa para cada arma:** arco = flecha, besta = virote, pistola/rifle = bala, pistola de dardos = dardo, escopeta = cartucho, estilingue = pedra lisa. O botão Munição alterna só entre as que você tem e que servem. Cada arma tem multiplicador de dano (`rmul`).
- **Narcóticos funcionam em bichos nocauteados** (narcótico, sedativo, cogumelo soporífero...), não só a narcobaga.
- **Novos:** 21 armas corpo a corpo + 24 variantes por material (ouro, obsidiana, quitina, queratina); 9 armas de longo alcance e 8 munições; 7 conjuntos de armadura (pelo, deserto, flak, obsidiana, anti-motim, hazmat, energia) + 16 roupas; 7 materiais de construção (palha, adobe, estufa, energia, madeira reforçada, obsidiana, cristal) em 5 peças cada; baús, estantes, armários, cofres e camas novos; 8 vegetais/bagas na natureza e ~45 pratos, chás e poções; 6 ferramentas melhores.
- **Falta (~40 itens):** granadas/explosivos, selas de plataforma, itens de pesca, corantes, troféus, peças de construção com formas novas (rampa, escada, janela, pilar, portão) que precisam de modelos e encaixe. Todos os itens novos usam ícones e modelos parecidos até ganharem os próprios.
- Teste: `tests/test_ext.tscn` (OK) e `test_all.tscn` (OK). Lista de itens: `tools/list_items.tscn`.

## v4.1 e v4.2 (Claude do chat do GitHub)
- **Voadores pousados (v4.1):** pteranodon, tapejara e pterodactyl agora DOBRAM as asas quando não estão voando e abrem ao voar (`fold` no shader de `scripts/voxel/glb_anim.gd`). Conferi por captura. Falta o planar e um pouso com as patas esticando.
- **Modelos olhando de lado (v4.1):** `pterodactyl`, `meganeura`, `wyvern_poison`, `plesiosaurus` e `shonisaurus` estavam virados de lado; corrigi em `YAW_FIX` (`glb_model.gd`) e conferi com `tools/shot_orient.gd` (cabeça à esquerda = olhando para a frente).
- **Barras de status (v4.2):** movidas para o canto superior direito, estilo ARK (barra com o ícone ao lado). Ícones `st_hp`, `st_stam`, `st_food`, `st_water`, `st_weight`, `st_o2` desenhados por nós. Não consegui abrir o jogo novo aqui (ele usa os assets das 4 ilhas), então NÃO conferi em captura: confirme no celular.
- **Árvore (152):** outra IA já fez a árvore balançar, afinar e cair (v3.8); descartei a minha versão para não duplicar.
- Ferramentas: `tools/shot_orient.gd`, `tools/shot_yawtest.gd`, `tools/shot_flyer_glb.gd`.

## v6.3 (G: mais itens + corpo de dino)
- `scripts/core/data_ark.gd` (arquivo novo, não mexe no data_ext.gd da outra IA): decoração (mesa, banco, cadeira, tapete, pilar, viga, escada, rampa, portões, grade, placa, estandarte, totem, vaso, muro, estátua, tocha de parede, poste de luz, barril), estações (fogueira de pedra, churrasqueira, forja, bancada de pedra), pesca (vara, isca, peixe cru/assado, sopa), bússola, saco de dormir, algemas, kit de reparo, esterco, fertilizante, 6 sementes e mais comidas. Total: **481 itens**.
- Corpo de dino: ao tomar dano sai sangue (respingos), ao morrer a poça de sangue cresce no chão. O corpo fica e dá para BATER nele para colher carne crua, pele e queratina (faca/machado/espada rendem mais, 4 golpes; sem ferramenta 8); quando acaba o corpo some. Antes só nascia uma sacola de restos.
- Os itens roubados pelo dino ainda caem numa sacola.


## v6.4 (efeitos e CPU)
- `creature.gd`: `_attack_fx` (poeira, fogo, gelo), `_roar_fx`. Pendência 131: 100%.
- `world.gd::_tick_creatures`: bichos a mais de 70 m rodam a IA 3x menos, e a mais de 140 m 6x menos (com o tempo somado), para o jogo não travar com mais dinos (139: 40%).


## v6.5 (colisão dos dinos)
- `creature.gd::_build_col`: cápsula do corpo + esfera da cabeça + cápsula da cauda (camada 4), ligadas só quando o dino selvagem está a menos de 40 m, vivo e solto. Jogador com máscara 1+4. Domados, nocauteados, mortos e voadores não colidem. Pendência 106: 100%.


## v6.6 (progresso)
- Progresso geral recalculado: ~62%.


## v6.7 (conferência de todos os dinos)
- Nova ferramenta `tools/shot_all.tscn` (folha de contato de todos os .glb, parados ou correndo): `xvfb-run godot --rendering-driver opengl3 res://tools/shot_all.tscn -- /tmp/folha.png run`.
- Gigantes (saurópodes, mamute, preguiça): passo mais curto e só a parte de baixo da perna mexe. Pendências 115 e 118: 100%.


## v6.8 (reprodução)
- Cada domado tem sexo (par/ímpar do id, mostrado ♀/♂ no nome), `ovo_<espécie>` para cada espécie (data_ark.gd), `world.gd::_tick_breeding/place_egg/_hatch`, filhote com tamanho 40%→100% (`grow`). Intervalo entre ovos: 15 min. O ovo colocado para chocar não é salvo se você sair do jogo antes de nascer. Pendência 73: 100%. Pendência 144 (outono) removida a pedido do usuário.


## v6.9 (nível 105)
- Nível máximo do jogador subiu de 80 para 105 (`player_data.gd`). Pendências 70, 71, 77 fechadas: o sistema já existia, faltava só o teto e conferir.


## v7.0 (telas)
- Aviso LEVEL-UP DISPONÍVEL depois do NÍVEL AUMENTADO; barras de Domesticação e Efetividade no painel do dino. Pendências 85, 89, 90, 92 fechadas (as telas Perfil e Engramas já existiam).


## v7 (Claude E + H + G, dez/2026) e EXIGÊNCIAS DO USUÁRIO
- **Prompt para abrir conversa nova:** `docs/PROMPT_NOVA_CONVERSA.md` (exigências completas do usuário: animações sem "massinha", texturas, FPS 90, ícones com foto, HUD estilo ARK, item certo na mão, Fjordur detalhado, etc.).
- **G:** construções do ARK funcionais (janela, vão, portal e portão de dino, pilar, rampa, escada, corrimão em 6 materiais; espinhos, lampião, tanque, canteiros, forja, torreta) com níveis do ARK; boleadeira; árvore derrubada não duplica mais; catálogo com 530 itens.
- **E:** Lúcia doma voadores e outros bichos (olha o céu, boleadeira, nocaute com flecha ou porrete, alimenta, faz e coloca a sela, vai te procurar); falas variadas, humor, fica brava ao repetir; XP 2,5x e níveis mais baratos.
- **H:** craft e engramas em páginas com busca (antes travavam), escolha de onde renascer ao morrer, ícones com plano B se o build não importou.
- **Pendências novas (0%):** ícones de HUD no estilo ARK (estamina/peso/vida) | item certo na mão | modelos 3D próprios dos itens novos | Fjordur detalhado (C) | montaria com animação por dino (A/B).

## v4.3 (Claude do chat do GitHub: montaria)
- **Flutuava ao montar:** o ponto do assento era para os PÉS do jogador, mas eu tinha posto na altura da sela; o corpo ficava ~90 cm no ar. Agora o assento é onde ficam os quadris. Corrigido em `creature.gd` (`refresh_saddle`).
- **Animação de subir:** ao montar, o jogador escala em arco até a sela em 0,8 s (braços agarram, pernas alternam) e depois fica na pose de cavalgar, inclinando para a frente quando o bicho corre (`Player.begin_mount`, `_mounted`).
- **Ícones de status:** refeitos em azul, estilo ARK: cruz (vida), raio (energia), coxa (comida), gota (água), peso KG e bolhas (fôlego). Nada de texto.
- **Ícones sem figura:** o carregador de ícones lê o PNG direto quando o Godot ainda não importou o arquivo (`UIKit.tex`).
- Prompt para trocar de conversa: `docs/PROMPT_CONTINUAR.md`.

## v7.1 (correções pedidas pelo usuário)
- Ataques sem esticar a malha (corpo rígido), respiração removida (pendência 158).
- Texturas de árvore/pedra agora carregam no celular (161). Flores raras (162). Árvore cortada não duplica mais (163). Mundo 3D congela com inventário aberto (164).
- Novas pendências 158 a 169 adicionadas com o que o usuário exigiu. PROMPT_NOVA_CONVERSA.md tem o resumo para abrir outra conversa.

## v7.2
- H: todo item sem foto ganha ícone gerado (forma por categoria + cor do item), nenhum slot fica vazio (165 a 50%; faltam fotos reais).

## v4.4 (C, celular): mapa vazio corrigido
- **Causa do "mapa abre vazio" (167)**: o `minimap.png.import` estava no repositório mas o arquivo importado não existia no build; `load()` devolvia nulo e o HUD desistia. Agora `hud.gd` (`_tex_from`) e `terrain.gd` tentam: importado -> ler o PNG direto -> montar na hora. O mesmo cuidado vale para QUALQUER textura nova: sempre ter plano B.
- Tarefa C marcada no HANDOFF como MINHA (4 ilhas, mapa assado, minimapa, ilhas amarelas, regiões/obeliscos/cavernas por lat/lon já em `world_gen.gd`: `REGIONS`, `OBELISKS`, `CAVES_NAMED`, `GEO`, `geo_of()`). Falta ligar no jogo: obeliscos, lat/lon na tela, regiões na tela de morte (a tela de morte é da H), neblina e ilha secreta.


## v7.3 (A: dinos novos com animação pronta)
- **10 dinos novos** com esqueleto e animação do próprio modelo: T-Rex, Giganotosaurus, Allosaurus, Estegossauro, Mamute, Raptor (Delta), Parasaurolophus, Pteranodon, Tapejara e Titanoboa. Os antigos (sem esqueleto) foram substituídos em `assets/modelos/`.
- **Ligados à IA** (`GlbModel._play`): cada estado do bicho escolhe a animação pelo nome (parado, andar, correr, atacar, atacar 2, rugir, dano, comer, desmaiado). Falta uma animação? Usa a mais parecida. Modelo com uma animação só fica parado na primeira pose. A velocidade da animação acompanha a do bicho.
- **Textura:** os arquivos ficam com a textura CHEIA (até 2048). No modo **Alto** não diminui nada. Em Batata/Muito leve (256), Leve (512) e Médio (1024) o jogo diminui sozinho ao criar o bicho (`GlbModel._limit_textures`).
- Medida do tamanho agora usa a pose real do esqueleto (`_skinned_verts`). `tools/prep_dino.py` prepara um modelo novo (tira animações que não usa e limita textura); `tools/shot_new.gd` tira a foto de lado.
- Ainda sem os novos: triceratops, ankylosaurus, deinonychus (ver pendência 160).


## v7.4 (B: mão em 1ª pessoa e item na mão)
- **Item na mão:** a pose de cada ferramenta foi conferida em fotos (`tools/shot_hold.gd` testa várias poses de uma vez). Agora a mão fecha em volta do cabo e a ferramenta aponta para frente e para cima (`GlbHuman.FP_POSE`). O arco fica na mão esquerda, em pé e menor.
- **Braços prontos em arquivo:** `assets/characters/fp_arms_m.res` e `fp_arms_f.res` (gerados por `tools/bake_fp_arms.gd`). O celular só carrega o arquivo em vez de recortar o corpo na hora (isso podia falhar e esconder a mão). Se o arquivo faltar, usa o jeito antigo.
- No computador a mão sempre apareceu; precisa o usuário confirmar no celular (pendência 166).

## v4.4 (conferência entre IAs, Claude do chat do GitHub)
- Conferi o que várias IAs fizeram na mesma coisa. Sem funções nem classes repetidas no código; receitas e engramas sem item inexistente (`tools/audit_data.gd`: 640 itens, 110 espécies, 498 receitas).
- Duplicado removido: meu `docs/PROMPT_CONTINUAR.md` (já existe `docs/PROMPT_NOVA_CONVERSA.md`).
- Duas IAs corrigiram o mesmo bug da árvore (D e G); no código só existe uma lógica (`resource_field.gd`, guarda contra a árvore cortada "ressuscitar"). OK.
- Selas só para bicho com modelo .glb (antes saíam selas de dinos escondidos); ícones das selas do rinoceronte lanoso e do pterodáctilo criados.

## v4.5 (C, celular): mapas refeitos pelas fotos do dono
- O dono mandou 4 fotos (1 The Island, 2 Fjordur, 3 Valguero, 4 Ragnarok). Ficou assim: The Island = foto 1 (a versão antiga usava o pergaminho, que é da RAGNAROK); Ragnarok = pergaminho; Fjordur = foto 2; Valguero = foto 3. Classificadores em `tools/map_ref/classify_refs.py`. Sequoias (Redwood) voltaram (zona SEQUOIA e árvores gigantes).
- PEDIDO NOVO: CAVERNA = BURACO PARA BAIXO (não portal). Pendência para a tarefa C/G. Foto de como está hoje: `tools/map_ref/refs/caverna_atual.jpg`.
- Prompt para continuar em conversa nova: `docs/PROMPT_NOVA_CONVERSA_MAPA.md`.


## v7.5 (A: ataque sem investida e sem esticar nos dinos novos; Triceratops; ícones)
- **Ataque dos dinos novos = só a animação do modelo** (abre a boca, mexe o pescoço). Tirei a investida para frente e o esticar da malha desses dinos (`creature.gd`). O ataque dura o tempo da animação e o dano sai na hora da mordida (45% dela; `glb_atk_len`/`glb_atk_hit`).
- **Dinos com uma animação só** (triceratops, allosaurus, raptor, tapejara, pteranodon): o ataque baixa a cabeça e o pescoço girando os OSSOS (`GlbModel.HeadDip`, um `SkeletonModifier3D`). Nada de esticar.
- **Triceratops novo** entrou: de pé (`ROT_FIX`), tamanho certo (a conta do tamanho tinha um piso que quebrava modelos pequenos) e mede o esqueleto no 1º quadro da animação.
- **Ícones:** 64 itens que estavam sem foto agora têm (selas novas renderizadas do modelo 3D; armas, poções, roupas, munição e sementes desenhadas com `tools/draw_icons.py`). Nome do item inteiro quando não há foto (`UIKit.short_name`).
- Dinos antigos (sem esqueleto) continuam com a animação antiga até chegarem modelos novos.


## v7.6 (A: animações feitas por código nos dinos com esqueleto)
- `scripts/voxel/proc_anim.gd` (`ProcAnim`): cria animações GIRANDO ossos (nada de esticar a malha), com os eixos descobertos pela geometria do esqueleto, então serve para qualquer modelo. Parte da pose do 1º quadro da animação do arquivo (ex.: asas abertas).
  - **Voar (`proc_fly`)**: asas batem (ombro, cotovelo, pulso com atraso, corpo sobe e desce). Usado no **Tapejara** (o arquivo só trazia a animação de pousar; ela virou a pose parada, pousada).
  - **Morder (`proc_attack`)**: abre a boca devagar, fecha rápido (dano em 45%), pescoço e cabeça baixam. Usado em quem tem osso de mandíbula e não traz ataque: **Allosaurus, Raptor, Tapejara**.
  - Triceratops (sem osso de mandíbula) continua baixando a cabeça (`HeadDip`).
- `tools/shot_new.gd` agora aceita `SEEK=<segundos>` (foto num ponto da animação), `VIEW=front` (de frente) e `ATK`.

- v4.6 (C): The Island corrigida: a REDWOOD é a bacia marrom do MEIO (antes eu pintei no sudoeste, errado) + mata ao redor; picos/montanhas levantados e vulcão no leste. Prompt completo para IA nova reescrito em `docs/PROMPT_NOVA_CONVERSA_MAPA.md`. Ainda falta rio de verdade, cavernas em buraco, obeliscos, neblina, lat/lon.

## v4.7 (C, celular): The Island com relevo de verdade
- `make_map.py` (só The Island): montanhas em cristas (neve só acima de 80 m, cinza abaixo), vulcão no leste (lat 31, lon 84) com cone, cratera e lava, rios/lagos com leito de 1 a 3 m e margens suaves, Redwood redonda (sem losangos).
- `patch_world_gen.py` agora acha o `world_gen.gd` sozinho (não precisa mais de /tmp/ps).
- Conferido: teste do jogo (6 ok) e imagem sombreada do relevo. A foto do jogo com a câmera virada para a montanha NÃO foi possível (o yaw do shot_game não vale).
- Falta na The Island: cavernas em buraco (E), obeliscos no jogo (F), neblina (G), lat/lon na tela (H), ilhas pequenas com nome (D), flores/grama/texturas (I).

## v4.8 (C, celular): cavernas em buraco e obeliscos
- `caves.gd`: boca escura no chão com anéis de degraus e pedras; descer andando para dentro (a tela escurece e clareia, sem portal brilhante); túnel de pedra com tochas, 3 caixas e escada com luz do dia no teto para sair; sem neblina lá dentro. Pontos de nascimento marcados (grupo `cave_spawn`, `Caves.spawn_points`) para bichos/chefes/artefatos que o dono colocar depois.
- Obeliscos: o obelisco fixo antigo saiu; entram os 12 de `OBELISKS` (3 por ilha, vermelho/verde/azul), e aparecem coloridos no mapa.
- `tools/shot_game.gd`: o ângulo (yaw) agora vale; modos `boca N` e `caverna N` para fotografar. Teste novo: `tests/test_caves_obelisks.tscn` (6 ok).
- Limite: a caverna ainda é uma sala embaixo do mapa com transição escura (o terreno é um mapa de alturas e não dá para furar de verdade).
## v7.7 — Auto-rig dos dinos antigos (piloto: Tarbosaurus)
- `tools/autorig.py <id>`: corta a boca na linha dos lábios, mandíbula vira osso separado, interior da boca escuro (teto/piso), ossos de cauda/coluna/pescoço/cabeça/pernas. Original guardado em `tools/orig/`.
- `ProcAnim.add_rigged` (parado/andar/correr) + `add_bite` (abre a boca devagar, fecha rápido): só giram ossos, nada estica. `GlbModel._setup_skeletal` cria o AnimationPlayer sozinho para modelos do auto-rig.
- Feito: tarbosaurus (verificado em fotos). Falta: carnotaurus, ceratosaurus, yutyrannus, baryonyx, spinosaurus, carcharodontosaurus e as outras categorias (precisa ajustar CFG de cada um).


## v4.9 (C, celular): Valguero com relevo e lagos; areia corrigida
- Valguero: cadeia de montanhas nevada ao norte, lago grande no centro (fundo até ~6 m), canyons do oeste/sudoeste com relevo, lagos menores com leito e margem. Mesma regra da The Island (`rich` em `make_map.py`).
- Corrigido: a areia aparecia em todo lugar baixo; agora só no mar (12 m) e junto de rios/lagos (3,5 m).
- Mundo abre em 2,4 s (`test_load_time`); teste do jogo e das cavernas OK.
- Falta na Valguero: cavernas/obeliscos já valem (gerados por `meta.json`); faltam rio amarelo ao sul do lago, cânions laranja de verdade (cor), conferir com a foto 123 do PDF.
## v7.8 — Auto-rig em série (teóricos carnívoros)
- Auto-rig aplicado (boca com mandíbula, andar/correr/morder por ossos): tarbosaurus, carnotaurus, yutyrannus, baryonyx, spinosaurus. `tools/autorig.py` acha a linha da boca sozinho (`auto_cfg`).
- Ceratosaurus e carcharodontosaurus: linha da boca errada no automático (precisam de CFG manual em `tools/autorig.py`) → continuam com o modelo antigo.
- Próximo: ajustar esses 2 e fazer as outras categorias (herbívoros, aquáticos, aves).

## v7.9 — Auto-rig: 14 carnívoros bípedes com mandíbula (boca abre/fecha por osso)
- Feito (boca verificada em fotos): tarbosaurus, carnotaurus, yutyrannus, baryonyx, spinosaurus, ceratosaurus, carcharodontosaurus, deinonychus, dilophosaur, utahraptor, troodon, compy, ornitholestes, feathered_raptor.
- `tools/autorig.py`: linha da boca por modelo em `CFG` (achada com `tools/shot_head.gd`, foto lateral com grade); `close` fecha boca que já vinha aberta; interior da boca escuro (sem "gengiva" rosa).
- Fora por enquanto (voltaram ao modelo antigo): eoraptor, therizinosaur, terror_bird (bico em gancho). Falta: quadrúpedes (anquilossauro, ceratopsídeos…), pescoçudos, aquáticos, voadores.
- Aviso: existe `scripts/voxel/glb_rig.gd` (outra IA, runtime) ainda sem uso no jogo; não misturar com este auto-rig.
- v7.9b: ceratosaurus ataca com CABEÇADA (chifre) — `HEADBUTT` em glb_model.gd + `add_bite(..., butt=true)`. Therizinosaur (ataca com garras) fica para quando o auto-rig ganhar ossos de braço (ataque de garra).

## v5.0 (C, celular): neblina do mapa, lat/lon e regiões
- Mapa cheio: tudo começa amarelo; o que você anda fica colorido em quadradinhos de 40 m (`World.fog`, salvo no jogo como `fog`). Ao chegar numa ilha o nome some. A ilha central secreta só aparece quando descoberta. Nomes de zonas e caixas só nos lugares já descobertos.
- Latitude/longitude do ARK (0 a 100, grade `GEO`) no mapa e na bússola do jogo.
- `World.respawn_regions()` devolve `{island, name, pos, lat, lon}` das regiões das ilhas visitadas (a letra H liga isso na tela de morte).
- Falta C: cachoeiras, sequoias/cerejeiras (conferir), planalto, deserto, ilhas pequenas com nome, texturas, Fjordur/Ragnarok. (Castelo e aldeia NÃO existem na The Island nem na Valguero: são da Fjordur.)

## v8.0 (C): Fjordur pelo mapa de referência
- `tools/map_ref/fjordur.py` desenha a Fjordur ponto a ponto por `refs/fjordur_hd.jpg` (foto 110 do PDF). Conferido: altura, bioma e zonas das outras ilhas ficaram iguais.
- Para refazer o mapa: `make_map.py composite_4_mapas.png /tmp/out` -> `fjordur.py /tmp/out` -> `patch_world_gen.py /tmp/out/meta.json` -> `bake_world.gd -- /tmp/out/island_base.raw`.
- **Bug achado (não corrigido nas outras ilhas, falta o dono autorizar):** `resource_field.gd` fazia `v % 9` nas árvores, então as sequoias gigantes (v 9, 10) e árvores mortas (11) nunca aparecem (viram árvore comum). A Fjordur usa índices 12+.

## v5.1 (C, celular): ilhas pequenas com nome e cânions laranja
- Nomes no mapa (aparecem quando a área é descoberta): Ilha dos Carnívoros (nordeste, "Dead Island") e Ilha dos Herbívoros (sudeste, lat 84-90 lon 85-90), conferido em ark.wiki.gg. As 2 ilhotas do noroeste/oeste ficam como "Ilhota do Noroeste/Oeste" (sem nome oficial). Lista em `WorldGen.SMALL_ISLANDS`.
- Valguero: planaltos do sudoeste ficam laranja (cânions), em `terrain.gd`.
- Falta C: cachoeiras, cerejeiras, planalto de cascatas, deserto, texturas de árvore/pedra, rio amarelo da Valguero, Fjordur e Ragnarok.
## v7.10 — Auto-rig: só ficam os que passaram na foto
- Mantidos com esqueleto/mandíbula (conferidos em fotos de perto, boca fechada e aberta): tarbosaurus, yutyrannus, baryonyx, utahraptor, dilophosaur, troodon, compy, ornitholestes, feathered_raptor, deinonychus.
- VOLTARAM ao modelo antigo por ficarem deformados (mandíbula "quebrada"/recorte serrilhado): carnotaurus, carcharodontosaurus, spinosaurus, ceratosaurus. Precisam de CFG manual (pivô da mandíbula) em tools/autorig.py.
- Modelos que já vêm com a boca aberta usam `close` (fecha a boca na hora de gerar). Ceratosaurus tem cabeçada (`HEADBUTT`) pronta para quando voltar.
- v7.10b: tentativa 2 (pivô da mandíbula manual) em carnotaurus/spinosaurus/ceratosaurus/carcharodontosaurus: ainda deformam (mandíbula descolada, pedaços pretos). Continuam no modelo antigo. CFGs ficaram em tools/autorig.py para quem continuar. Eoraptor/therizinosaur/terror_bird e quadrúpedes: não feitos (auto-rig não passou na foto).

## v7.11 — Corte limpo da boca (autorig.py)
- O corte da boca agora PARTE os triângulos na linha (cada lado ganha cópia do vértice) em vez de apagar: sem buracos nem pedaços pretos com a boca fechada.
- Com isso entraram: ceratosaurus (ataque de CABEÇADA, boca fixa) e carcharodontosaurus. Total com esqueleto: 12 dinos.
- Ainda no modelo antigo: carnotaurus e spinosaurus (mandíbula/pescoço deformam), eoraptor, therizinosaur, terror_bird e os quadrúpedes.

## v7.12 — carnotaurus e spinosaurus com esqueleto (14 no total)
- Ajuste manual: carnotaurus (cabeça curta, mandíbula articula bem atrás) e spinosaurus (linha da boca baixa, pescoço mais baixo). Verificados em foto (boca fechada/aberta, ataque).
- Faltam: eoraptor, therizinosaur, terror_bird e os quadrúpedes.


## v5.2 (C, celular): árvores diferentes por região (The Island e Valguero)
- Corrigido: as sequoias gigantes da Redwood eram desenhadas como árvore comum (`v % 9`). Agora o número da árvore vale direto (`resource_field.model_name`).
- 5 árvores novas (`smooth_props.gd`): acácia (16), bétula (17), oliveira (18), cerejeira rosa (19), selva alta (20).
- `WorldGen._regional_tree`: The Island = selva alta no sul, savana de acácia no leste, mata fria/bétula no noroeste; Valguero = taiga ao norte, oliveiras nos campos do leste, acácias e árvores secas no oeste/cânions; bosques de cerejeira em manchas raras.
- Redwood agora só na bacia grande do meio (antes aparecia em manchas pelo mapa todo). Cânions laranja só no oeste da Valguero.
## v7.13 — Auto-rig de QUADRÚPEDES (6 herbívoros)
- `tools/autorig.py` ganhou modo quadrúpede (`quad`/`auto_quad`): 4 pernas (upleg/loleg/foot _LF/_RF/_LH/_RH), coluna, cauda, pescoço, cabeça; sem mandíbula (`nojaw`), a gola (frill) segue a cabeça. `ProcAnim.add_rigged` anda/corre com marcha diagonal; ataque = cabeçada.
- Feito (conferido em foto): centrosaurus, einiosaurus, kosmoceratops, pachyrhinosaurus, ankylosaurus, nodosaurus. Total com esqueleto: 20 dinos.
- Falta: eoraptor, therizinosaur, terror_bird e outros quadrúpedes/pescoçudos/aquáticos.

## v7.14 — Auto-rig: mais 5 quadrúpedes (25 dinos/animais com esqueleto)
- woolly_rhino, paraceratherium, direwolf, smilodon, cave_bear (modo `quad`, sem mandíbula; ataque = cabeça/pescoço). Conferidos em foto (andar + ataque).
- Total com esqueleto próprio: 25. Ainda antigos: eoraptor, therizinosaur, terror_bird, pescoçudos, aquáticos, voadores, iguanodon etc.

## v7.15 — Correção do andar (pernas "lâmina")
- Quadrúpedes: passo mais curto (`cfg` quad em `ProcAnim.add_rigged`), foto mostrava perna dobrada demais virando lâmina achatada.
- Tornozelo com peso suave (sem corte duro) em todos; contra-giro do pé 0.6. Os 25 modelos foram regerados e conferidos em foto (andar).

## v8.1 (C): mundo menos repetido
- Pedido do dono: andava e parecia sempre o mesmo lugar. `gen_resources`: clareiras e bosques em manchas de ~60 m, tamanho de árvore por bosque, pedras gigantes como ponto de referência; neblina um pouco menor (`world_sky.gd`).
- Para refazer só árvores/pedras (terreno igual): `godot --headless --path . --script res://tools/rebake_res.gd`.

## v7.16 (IA A) — conferência das pendências
- Pendências 158 (90%) e 160 atualizadas; 159 subiu para 50% após foto de montaria (jogador sentado na sela, sem flutuar).
- Não rigados ainda: eoraptor, therizinosaur, terror_bird, pescoçudos, aquáticos, voadores.

## v8.2 (C): titanoboas e artefatos nas cavernas
- Ao descer: 2 titanoboas no chão da caverna (somem ao sair) e o artefato no fundo (10 artefatos `art_*`; volta a aparecer se você não tiver um). Duas cavernas novas na The Island: Lava e Brejo. Teste: `tests/test_cave_boss.tscn`.
- Broodmãe = Astuto + Caçador + Imenso. FALTA: modelo .glb de aranha (não existe no projeto) e a luta do chefe.


## v5.3 (C, celular): Valguero pelas fotos do PDF + bichos diferentes por ilha
- Fotos da Valguero no PDF (conferido olhando todas as páginas): cânion de mesas brancas/cinza com topo verde e cachoeiras (22, 29, 120, 124), vale laranja (88, 113), colinas verdes com falésia escura e torre (16, 18, 92, 114), mapa (123, `refs/valguero.jpg`). A foto 122 é da Fjordur.
- `make_map.py` (Valguero): rocha cinza do oeste/sudoeste vira mesa em degraus de 9 m com topo verde (campo) sobre vale laranja mais baixo.
- `World.FAUNA_PREF`: cada ilha tem os bichos dela (The Island: spino, titanoboa, diplodoco, ptera, dodo, stego...; Valguero: anquilo, terizino, mamute, direwolf, alossauro, megatério...). Na outra ilha só 15% da chance. Teste em `tests/test_caves_obelisks.tscn`.
- Falta Valguero: cachoeiras nas mesas, rio amarelo, torre/ruínas, textura de rocha clara nas falésias.

## v5.4 (C, celular): Valguero completa (cachoeiras, torres, ruínas, rio amarelo, rocha clara)
- Novo `scripts/world/valguero_scenery.gd` (`ValgueroScenery`): 12 cachoeiras nas falésias do cânion (fita branca + lagoa turquesa), 2-3 torres de pedra no topo das mesas (foto 92/114) e 7 ruínas com portal de colunas (fotos 80/100). Tudo gerado do relevo, leve. Registre a classe em `.godot/global_script_class_cache.cfg` se der "not declared".
- Faixa amarela de areia ao sul do lago grande; falésias do cânion mais claras (calcário) no `terrain.gd`; mesas sem neve (a linha de neve de 27 m não vale no cânion).
- Picos nevados da Valguero só no norte (antes se somavam com as mesas).
- `tools/shot_game.gd`: modos `cachoeira N`, `torre N`, `ruina N`. Teste novo confere as contagens.
- Falta Valguero: cachoeira animada, água de verdade nas lagoas, mais torres (só 2 cabem em colinas planas).

## v5.5 (C, celular): torre tirada da Valguero
- O dono confirmou: castelo/torre numa colina é da FJORDUR. A torre de pedra saiu da Valguero (`ValgueroScenery._build_towers` não cria mais). As fotos 16, 18, 92 e 114 (colina verde com torre) são da Fjordur, não da Valguero.
- As ruínas em portal (fotos 80/100) continuam na Valguero só até o dono confirmar se são dela.

## v5.6 (C, celular): ruínas tiradas da Valguero
- Dono confirmou: o portal de pedra (fotos 80 e 100) é da FJORDUR. `ValgueroScenery._build_ruins` não cria mais. A Valguero fica só com cachoeiras (as torres e ruínas só voltam se o dono mandar foto da Valguero com elas).

## v5.7 (C, celular): fotos da Valguero confirmadas pelo dono
- Fotos DA VALGUERO: 22, 29, 120, 124 (cânion de mesas calcárias com cachoeiras e lagoas) e 123 (mapa). NÃO são da Valguero: 88 (vale laranja), 16/18/92/114 (colina com torre), 80/100 (portal de ruínas), 122 (Fjordur).
- Chão do cânion da Valguero agora é calcário claro dourado (antes vermelho-laranja, que era da foto 88).

## v8.3 (C): cavernas naturais
- `scripts/world/cave_layout.gd`: túneis tortos, fundos (descem ~18 m), ramais para os lados e volta que fecha o labirinto, teto em abóbada, cristais tortos, estalactites; lava (poças que queimam), neve, brejo, tek e pedra. Luz pintada nos vértices (sem luz dinâmica).
- A malha só existe enquanto o jogador está dentro; o mundo de cima fica escondido. Fotos: `tools/shot_cave.tscn`.
- FALTA: testar FPS no celular; aranha (.glb) e chefe.

## v8.4 (C): acabamento da The Island
- 8 cachoeiras na The Island; capim baixo e mais claro; areia e neve menos estouradas; tronco da sequoia mais escuro. Fotos: `tools/shot_tour.tscn`. Prompt para a próxima IA: `PROMPT_TAREFA_C.md`.

## v5.8 (C, celular): cachoeiras animadas nas duas ilhas
- `ValgueroScenery`: água caindo animada (shader leve com listras que descem) e lagoa turquesa na base. Valguero 12 cachoeiras; The Island até 8 (feitas pela outra IA da letra C em v8.4, `_build_island_falls`; eu removi minha versão duplicada).
- `tools/shot_game.gd`: modo `cachoeiraI N` para a The Island.

## v8.5: otimização geral
- Sombra desligada no Médio; teto de 90 FPS; céu/luz atualiza 4x por segundo; menos nuvens; caixas longe não são desenhadas; resolução automática mira 55 FPS. Medido no Médio (3 pontos): cerca de 25% menos triângulos e 10-16% menos desenhos. FPS no celular NÃO foi testado. Medidor: `tools/perf.tscn -- medio x z`.

## v7.17 (IA A) — esqueleto em TODOS os modelos que faltavam
- Novo `tools/autorig2.py` (auto-rig geral): acha a coluna (s0..s9, cauda→cabeça) caminhando pela malha, põe asas `wing_*`, nadadeiras `flip_*` e pernas `leg_*` (3 ossos cada), pesos por distância. Original em `tools/orig/`.
- Animações por código: `ProcAnim.add_free` (proc_walk/run/idle/attack): pescoçudos andam com 4 pernas, aquáticos ondulam o corpo e batem as nadadeiras, voadores batem as asas; ataque = bote da cabeça.
- Gerados: brachiosaurus, brontosaurus, diplodocus, mamenchisaurus, nigersaurus, titanosaur, basilosaurus, elasmosaurus, helicoprion, ichthyosaurus, kronosaurus, liopleurodon, mosasaurus (sem nadadeiras), plesiosaurus, shonisaurus, tylosaurus, pterodactyl, microraptor, meganeura, wyvern_ice, wyvern_poison.
- `tools/autorig.py` agora também faz terror_bird, eoraptor, therizinosaur, deinocheirus (sem mandíbula: bico/cabeça estranhos; atacam com o pescoço).
- NÃO feitos: wyvern_light (malha sem normais), iguanodon, megatherium, ground_sloth (esqueleto automático errou). Só visto em foto no PC, falta testar no celular.

## v7.18 (IA A) — otimização de memória/nós (crash do celular)
- `resource_field.gd`: antes cada árvore/pedra tinha um nó de colisão (~28 mil nós) e cada grupo tinha um MultiMesh de toco. Agora: colisão só das árvores/pedras a 70 m do jogador (um corpo só, ~100 formas, atualizado a cada 0,4 s em `world.gd`), e o MultiMesh de tocos só nasce quando a primeira árvore do grupo cai.
- Medido (desktop, Médio, The Island): nós 29.9 mil → 10.9 mil; objetos 44.9 mil → 23.5 mil; RAM 259 → 201 MB. Alto: RAM ~260 MB, vídeo ~150 MB antes disso.
- Ferramenta nova `tools/mem.tscn -- qualidade x z [x z ...]` mede RAM, texturas, vídeo, nós e quem tem mais nós.
- Falta: ainda ~9.8 mil MultiMeshInstance (grupos de 48 m × variante); testar no celular. `tests/test_bonk` já falhava antes ("dino ficou tonto ao bater na parede"), não é desta mudança.

## v8.6: otimização das outras ilhas
- Todas as ilhas: menos capim, terreno distante mais simples (`lod_bias` por qualidade), bichos escondidos pela neblina não são desenhados, botão "Turbo (FPS)" (antes Batata). Medido no Médio na Fjordur: ~25% menos triângulos. FPS no celular NÃO testado.
## v7.19 (IA A) — otimização das outras ilhas
- Medi as 4 ilhas (Médio): The Island, Fjordur, Valguero e Ragnarok ficam iguais (~10,8 mil nós, ~195 MB de RAM, 100–130 MB de vídeo), porque o mundo todo é uma cena só; o peso vem quase todo do `resource_field` (árvores/pedras/mato).
- Pedras agora agrupam em blocos de 64 m e mato/samambaia em 96 m (árvores seguem 48 m por causa do LOD): nós 10,9 mil → 9,3 mil, objetos 23,5 mil → 20,2 mil. Visual igual (só muda o agrupamento).
- `tools/mem.gd` também imprime quantos grupos cada tamanho daria.


## v8.7: Fjordur com castelos (fotos aprovadas pelo dono)
- Dono confirmou que são da Fjordur: fotos 2,4,6,7,8,9,10,12,13,14,23,27,28,30,36,39,40,46,53,78,81,86,87,89,101,103,111,112,126,130,1,32.
- `fjordur_scenery.gd`: 3 castelos, ponte em arcos, forte, vila; cerejeiras no lago; 9 cachoeiras.
- ATENÇÃO: a regeração do mapa tinha apagado a Fjordur desenhada; agora `make_map.py` roda `fjordur.py` sozinho.
- Falta: gelo turquesa (112), cristais de gelo (101), cristal flutuante (86/32), ruína dourada no desfiladeiro (36).
## v7.20 (IA A) — ilhas longe não pesam mais (streaming de árvores/pedras/mato)
- Pergunta do Danilo: "a ilha pesa mesmo eu não estando nela?" — sim: antes todas as árvores/pedras/mato das 4 ilhas ficavam criadas (só escondidas pela distância).
- `resource_field.gd`: o mundo é dividido em regiões de 256 m; os desenhos (MultiMesh) só são criados perto do jogador (alcance de visão + 40 m) e apagados quando ele se afasta (+160 m). `stream()` é chamado em `world.gd` a cada 0,4 s (2 regiões por vez; ao teletransportar/trocar de ilha cria tudo de uma vez). Árvores cortadas continuam cortadas ao reaparecer.
- Medido (desktop): nós 9,3 mil → 1,7–2,9 mil; objetos 20 mil → 5–7,6 mil; RAM ~195 → ~145 MB. Foto antes/depois na floresta e na neve: idêntica.
- `tools/shot_tour.gd` aceita `tree,N,yaw` (fica ao lado da N-ésima árvore). `tests/test_oldsave` já falhava antes ("save antigo ganha o Caio").

## v7.21 (IA A) — regiões longe só ESCONDEM (não apagam)
- Danilo não gostou de apagar. Agora `ResourceField.stream` só esconde (`visible=false`) as regiões longe; voltar é instantâneo, sem árvore aparecendo do nada. Só passando de `MAX_CACHE`=40 regiões escondidas as mais distantes são apagadas (limite de memória).
- Medido (Médio, ida e volta entre ilhas): ~150 MB RAM, ~3,8 mil nós (antes do streaming: ~195 MB, 9,3 mil). Fotos iguais.

## v5.9 (C, celular): Valguero otimizada (medida)
- Medido (`tests/test_valguero_perf.tscn`): Valguero tem 3.309 objetos (Island 4.223, Fjordur 3.391, Ragnarok 3.901), no máximo 18 por quadrado de 40 m, cena de cachoeiras em ~10-25 ms com 40 nós. Já era leve.
- Feito: cachoeiras e lagoas só são desenhadas até 450 m; entrada e túnel das cavernas até 320 m (`visibility_range_end`). O teste novo falha se a Valguero passar de 4.500 objetos, 24 por quadrado ou 200 ms.
- Abrir o mundo: ~0,55 s de montagem + o resto é construir terreno (igual nas 4 ilhas); a Valguero não pesa a mais.

## v6.0 (C, celular): Ragnarok pelas fotos
- Fotos da Ragnarok: pergaminho (118, `the_island_pergaminho.png`), mapa 4 ilhas (121), lago de neve (112), vale/deserto laranja (88, 113). Vulcão Mount Gunners no centro-norte (cratera redonda do pergaminho, lat 39 lon 66).
- `make_map.py` (Ragnarok): mesmo relevo rico das outras (montanhas, rios, lagos); deserto grande no centro/sudeste com dunas suaves e poucas mesas em degraus; marrom escuro do desenho no deserto virou deserto (antes virava rocha e dava uma placa branca); massa de neve ao norte; vulcão com cone, cratera e lava; selvas NO/NE/SO.
- `terrain.gd`: deserto laranja (planalto da Ragnarok) sem neve por altura.
- `WorldGen._ragnarok_tree`: selva alta nas selvas, sequoias e pinheiros ao redor do lago da neve, acácias e árvores secas no deserto.
- Fauna da Ragnarok (`FAUNA_PREF` "R"): wyverns, griffin, ceratosauro, concavenator, utahraptor, megaraptor, amargasaurus, etc.; os da The Island/Valguero aparecem a 50%.
- Falta Ragnarok: lagos grandes de verdade no meio, rios de lava, ruínas nórdicas, cachoeira WhiteDove, abismo do Wyvern, conferir com o dono.


## v8.8: relevo imperfeito e comparação das 32 fotos
- `tools/map_ref/rough.py` (roda no make_map): ondulações, morrotes e paredões nos fiordes. Luz menos estourada e neblina azulada. Construções/cachoeiras só são desenhadas na ilha do jogador. Detalhes: cristais de gelo, lago congelado, cristal flutuante, ruína, torre, colunas.
- `tools/shot_fotos.tscn -- 0 16` e `16 32` tiram as fotos comparativas. AINDA NÃO ESTÁ IGUAL: falta trocar árvores em cone por pinheiros detalhados, textura de rocha/chão e cores mais escuras.

## v8.9: visual em todas as ilhas
- Pinheiros e sequoias com galhos (no lugar de cones lisos), verdes mais escuros, menos saturação, rocha nas encostas, relevo imperfeito. `tools/shot_fotos.tscn -- 0 12 tema` e `12 24 tema` comparam The Island, Valguero e Ragnarok. FALTA: os cânions brancos da Valguero (fotos 22/29/120) não aparecem como na foto; rocha precisa de textura.

## v9.0: cânions da Valguero
- `rough.py`: blocos de pedra em degraus (6/12/18 m) no sudoeste, mata em cima. Ainda saem pontudos e com neblina; a foto do ARK tem topos mais retos.

## v6.1 (C, celular): Ragnarok com lagos, cachoeiras e rios de lava
- Lagos: lago da neve (lat 31 lon 78) e lago do meio do deserto (lat 52 lon 50) em `make_map.py`.
- `ValgueroScenery`: 6 cachoeiras nas selvas da Ragnarok (WhiteDove Falls) e 5 rios de lava (fita laranja animada) saindo da cratera do vulcão.
- Conferido: teste conta 6 cachoeiras e 5 rios de lava; lago visto em foto do jogo. Os rios de lava NÃO foram vistos em foto (o personagem morreu perto do vulcão).
- Falta Ragnarok: ruínas nórdicas (só com foto confirmada), abismo do Wyvern, conferir no celular.

## v6.2 (C, celular): vulcões sem neve, lava conferida em foto
- Corrigido: as encostas dos vulcões (The Island e Ragnarok) ficavam brancas pela regra de neve por altura. Agora vulcânico/lava não tem neve.
- Rios de lava da Ragnarok conferidos em foto do jogo (fitas laranja descendo do cone).
- `tools/shot_game.gd`: `SEGURO=1` remove os bichos e dá vida alta na foto; modo `lava N`.
## v9.1: The Island e desempenho
- Vulcão escuro com cratera e rios de lava; picos da The Island mais altos; paredões com textura em pé e camadas; pedras e pinheiros na beira d’água; neblina menor; cânion da Valguero em blocos largos com pouca árvore.
- Pinheiros/sequoias mais leves: medido no Médio, 317k->205k e 454k->176k triângulos em dois pontos. FPS no celular NÃO testado.


## v6.3 (C, celular): abismo do Wyvern e ruínas na Ragnarok (TESTE, a confirmar)
- O dono disse "acho que sim" para as fotos 111/98/105 (ruínas) e 43/90/74 (abismo): feito como teste, fácil de tirar. Foto 53 é da Fjordur.
- Abismo: vala torta de ~48 m de largura e até 24 m de fundo no deserto (`make_map.py`). Ruínas: 5 portais de pedra (`_build_ragnarok_ruins`).

## v6.4 (C, celular): Redwood da The Island separada, no centro, marrom e perigosa
- Redwood = oval inteiro no CENTRO (lat 38-58, lon 23-53) com borda irregular; chão marrom morto (cor do bioma 8), sequoias gigantes, muita vegetação baixa (arbustos e samambaias), montanha com caverna dentro.
- Mata escura em volta (anel, bioma 3 só aqui): árvores altas e pinheiros bem juntos; zona SEQUOIA para os bichos.
- Mais perigo: na zona SEQUOIA os carnívoros pequenos/médios (raptor, carnotauro...) têm 2,5x de chance (`_build_spawn_table`).
- Otimizado: The Island 4.400 objetos (limite do teste de carga), mundo abre em ~2,6 s.

## v9.3: Redwood em todas as ilhas
- Pedido do dono: manchas marrom-escuras dos mapas viram Redwood (Ragnarok norte, Valguero, Fjordur nordeste); deserto e laranja continuam. Chão com folhas secas, mais galhos, mato mais escuro, paredão na The Island.

## v6.5 (C, celular): gelo e basalto
- Novo `scripts/world/ice_basalt_scenery.gd` (`IceBasaltScenery`): 12 aglomerados de cristais e 4 costelas gigantes na neve, e 14 aglomerados de colunas de basalto em volta dos vulcões. Gerado do relevo, com corte de distância (520 m / 480 m). Conferido em fotos do jogo.
- `tools/shot_game.gd`: modos `cristal N`, `costela N`, `basalto N`.

## v6.6 (C, celular): lagoas com ondas e mais lugares secretos
- Lagoa de cada cachoeira agora tem água com ondas que se espalham (shader leve, só cilindro de 20 lados).
- `Caves._scenic_secrets`: 18 tesouros escondidos nos cenários (lagoas, cristais, costelas, basalto) com loot raro (2 itens raros). Total de lugares secretos: 28.

## v9.4: paisagens das fotos e desempenho
- `tools/map_ref/paisagens.py`: fiorde fundo na Fjordur, mesas e montanha no deserto da Ragnarok, rios de lava e encosta escura no vulcão da Ragnarok, ilhotas no lago da Valguero.
- Redwood mais leve (menos galhos e mato): no ponto medido, Médio, 300k->202k triângulos. FPS no celular NÃO testado.

## v6.7 (C, celular): cores do mapa, redemoinho e menos desenho escondido
- Mapa (minimapa): Redwood MARROM, mata escura em volta verde-escuro, pedra CINZA, vulcão e lava LARANJA, neve branca, deserto da Ragnarok laranja. Redemoinho de Asgard (Fjordur, ilha pequena do sudeste) desenhado girando no mapa quando a área é descoberta (`WorldGen.WHIRLPOOLS`).
- A neve da Ragnarok no desenho estava grande demais; reduzida.
- Otimização: dentro de caverna o jogo também desliga cachoeiras, lava, gelo e basalto (`Caves._surface`), além do terreno e da vegetação; tudo que adicionei tem corte de distância.
- Se o mapa aparecer com cores antigas no seu Godot, abra o editor uma vez para reimportar `assets/map/minimap.png` (cache `.godot` velho).
- `tools/shot_game.gd`: `REVELAR=1` mostra o mapa todo descoberto.

## v9.5: só desenha a ilha do jogador + comparações de terreno
- `island_cull.gd`: obeliscos, arcos, castelos, cachoeiras e cristais das outras ilhas ficam escondidos e desligados (teste em test_caves_obelisks). Terreno e árvores já só existem perto do jogador.
- `tools/shot_fotos.tscn -- 0 16 fj` e `16 32 fj`: 32 fotos da Fjordur comparadas por tema (pico, cachoeira, neve, lago).

## v9.6: fotos corrigidas da Fjordur
- Castelo do penhasco (foto 4), forte na mata (53), vilas, cristal no pico, cachoeiras na mata. `tools/shot_fotos.tscn -- 0 32 fj`. Ainda diferentes: 4, 7, 12, 30, 36, 112 (falta penhasco alto, cachoeira atrás das cerejeiras, vale com lago, plataforma de neve).
## v3.3 (Claude do chat do GitHub): Lúcia não fica mais travada
- Rodei uma simulação de 10 minutos da Lúcia (`tests/sim_lucia.tscn`): ela ficava **travada para sempre** no mesmo ponto, com o objetivo "coletar" (ou "beber") e velocidade 4,4, sem sair do lugar nem desistir.
- Criei o **vigia anti-travamento** (`_watchdog` em `bot_manager.gd`): se um bot fica 45 s no mesmo lugar com um objetivo de movimento, desiste daquele recurso (guarda numa lista de "ruins") e tenta um caminho novo. Na simulação ela passou a andar, pegou o machado e foi beber.
- A Lúcia "branca" do print vinha de um erro de textura que já foi corrigido na v1.7 (arquivos `T_Eye_Normal_png.png` e `T_Hair_1_Normal_png.png`).


## v9.7: trava ao andar
- Causa: o modelo .glb de cada dino carregava na hora em que ele aparecia (100 a 150 ms). Agora carrega em segundo plano antes (`GlbModel.ready_to_use`). Medidor: `tools/hitch.tscn -- x z dx dz`.
