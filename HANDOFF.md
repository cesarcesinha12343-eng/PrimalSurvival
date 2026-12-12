# HANDOFF - PrimalSurvival (jogo estilo ARK no Godot, para CELULAR)

Versão atual: **v1.5**. A próxima é a **v1.6**.
Leia este arquivo INTEIRO. Depois leia **`docs/CONVERSA_COMPLETA_COM_CLAUDE_PRINCIPAL.md`** (a conversa inteira do usuário com o Claude que criou o jogo, sem resumo: é lá que estão todos os pedidos e o que ficou pendente) e `docs/PEDIDOS_DO_USUARIO.md` (a lista dos pedidos com o status de cada um). Depois leia **`docs/FALTANDO_ARK.md`** (o que falta no jogo comparado ao ARK, bem detalhado) e OLHE as imagens de `docs/referencias/ui_e_personagens/` (como o usuário quer a interface, os itens e os personagens; veja o `LEIA-ME.md` de lá; podem chegar fotos novas nessa pasta). Leia também o `README.md` (histórico do que cada versão fez). Só então mexa em algo.

---

## 1. O que você precisa saber sobre o usuário
- Joga no **celular Android**. Tudo tem que funcionar com toque e ficar leve.
- Usa conta grátis: o limite dele acaba rápido. Respostas CURTAS, em português simples. Sem testes longos.
- Quer o jogo pronto até a próxima semana.
- Já pediu várias vezes "melhore MUITO, não pouco". Faça a sua tarefa por inteiro.
- Já se irritou porque IAs anteriores esqueceram pedidos, trocaram coisas que estavam boas e fizeram animação ruim. Por isso: não desfaça o que funciona e não esqueça nada de `docs/PEDIDOS_DO_USUARIO.md`.

## 2. Regras obrigatórias
1. **Commit e push a cada etapa pequena.** O limite pode cortar você a qualquer hora e o que não foi enviado se perde.
2. **Escreva o que fez no FIM do `README.md`**, numa seção nova (`## v1.6`, `## v1.7`...), em português simples, no mesmo estilo das anteriores. É o diário que o usuário lê.
3. **Atualize o QUADRO DE PENDÊNCIAS no topo do `README.md`** (a % de cada item que você mexeu; ao chegar em 100% mova para ✅ CONCLUÍDO; pendência nova = linha nova com 0%). Atualize também sua linha na tabela da seção 9 deste arquivo antes de parar.
4. **Mexa só nos arquivos da sua tarefa** (seção 6). Se precisar mexer em arquivo de outra tarefa, faça mudança mínima e escreva isso no README. Antes de enviar, `git pull --rebase`.
5. **NUNCA escreva o token do GitHub em arquivo.** O repositório é público e o GitHub apaga o token se ele aparecer.
6. **Personagens:** use SÓ os modelos de `assets/characters/` (seção 5). Não crie personagem próprio, não deforme, não substitua.
7. **Mãos em 1ª pessoa:** são as mãos e braços do personagem de verdade (mesmo modelo, mesmo esqueleto). A mão antiga (blocos/dedos feitos à mão) NÃO volta.
8. **Dinossauros:** iguais aos do ARK. Sem degraus de bloco.
9. Não crie imagens de "especificação" para o usuário. Entregue o jogo funcionando.
10. O jogo tem que ficar **IGUAL AO ARK** (visual, interface, itens, sistemas). O usuário disse que ainda não está. Use as imagens de referência e o ARK Wiki.

## 3. Como começar (passo a passo)
1. Clonar: `git clone https://github.com/cesarcesinha12343-eng/PrimalSurvival.git` e `cd PrimalSurvival`.
2. Configurar: `git config user.name "Claude"` e `git config user.email "claude@users.noreply.github.com"`.
3. Instalar o Godot (se você tem terminal): baixe **Godot 4.3** ou **4.7.2** (linux x86_64) em `github.com/godotengine/godot-builds/releases`, descompacte, use `--headless`.
4. Importar: `godot --headless --path . --import` (demora na primeira vez).
5. Testes rápidos: `godot --headless --path . res://tests/smoke_main.tscn` e `res://tests/test_all.tscn`.
6. Enviar: `git add -A && git commit -m "..." && git push https://x-access-token:TOKEN@github.com/cesarcesinha12343-eng/PrimalSurvival.git main` (o usuário te dá o TOKEN no chat).
7. Se você NÃO tem terminal: edite os arquivos `.gd`/`.tscn`/`.md` e entregue-os INTEIROS ao usuário, dizendo a pasta de cada um.
8. Pesquise na internet quando precisar: ARK Wiki `ark.wiki.gg`, docs do Godot `docs.godotengine.org`.
9. O usuário abre o jogo assim: baixa o zip do GitHub, extrai, no Godot clica em Importar > `project.godot` > F5.

## 4. Onde fica cada coisa
- `scripts/core/` dados e sessão. `data.gd` tem as espécies (lista `SP`), itens e receitas.
- `scripts/world/` terreno, geração da ilha (`world_gen.gd`), cavernas (`caves.gd`), céu, recursos.
- `scripts/actors/` jogador (`player.gd`), criaturas (`creature.gd`), esqueleto humano (`human_rig.gd`).
- `scripts/bots/` sobreviventes: `bot_manager.gd` (Lúcia, Caio, outros), `human_animator.gd`.
- `scripts/voxel/` e `assets/voxel/` modelos e malhas dos dinos e objetos (geradas por `tools/`).
- `scripts/ui/` HUD, menu, controles. `scripts/survival/` inventário e atributos. `scripts/save/` saves e backups. `scripts/network/` rede (só esqueleto).
- `tools/` geradores (ilha, ícones, malhas). `tests/` testes.
- `assets/textures/` 30 materiais ambientCG 1K (cada pasta tem um `.tres` de material). **Ainda NÃO usados.**
- `assets/characters/` os personagens (seção 5).
- `docs/referencias/fotos_numeradas_1-130.pdf` fotos do ARK. `docs/ESPECIES.md` lista dos 48 dinos.

## 5. PERSONAGENS (pacote Universal Base Characters, CC0)
Pasta: `assets/characters/`. Veja também `assets/characters/LEIA-ME.md`.

**O que o pacote tem:**
- 2 corpos: `corpos/Superhero_Male_FullBody.gltf` (masculino) e `corpos/Superhero_Female_FullBody.gltf` (feminino). Olhos e sobrancelhas já vêm no corpo.
- Peles: a que vem nos arquivos é a escura (`T_Superhero_*_Dark`/`T_Superhero_Male_Dark`). A clara está em `pele_clara/`.
- Cabelos (arquivos separados): `Hair_Beard`, `Hair_Buns`, `Hair_Buzzed`, `Hair_BuzzedFemale`, `Hair_Long`, `Hair_SimpleParted` e sobrancelhas `Eyebrows_Female`/`Eyebrows_Regular`.
  - USE os de `cabelos_presos_na_cabeca/` (já presos ao osso da cabeça, seguem o personagem). Os de `cabelos_origem_zero/` ficam na origem e teriam que ser posicionados à mão.
- Esqueleto de **65 ossos** estilo manequim da Unreal (`Head`, `neck_01`, `index_01_l`, dedos completos etc.). Tem dedos: dá para fechar a mão no cabo da ferramenta.
- **O pacote NÃO tem NENHUMA animação.** Esse é o ponto mais importante da tarefa B (veja lá).

**Quem usa qual personagem:**

| Quem | Corpo | Cabelo | Pele |
|---|---|---|---|
| Jogador | Masculino | `Hair_SimpleParted` + `Hair_Beard` + `Eyebrows_Regular` | a escolha do usuário no menu Perfil (escura ou clara) |
| **Lúcia** | **FEMININO** | `Hair_Long` | clara |
| **Caio** | Masculino | `Hair_Buzzed` | escura |
| Outros sobreviventes | sorteio dos 2 corpos | feminino: `Hair_Buns` ou `Hair_BuzzedFemale` ou `Hair_Long`; masculino: `Hair_SimpleParted`, `Hair_Buzzed`, com ou sem `Hair_Beard` | sorteio escura/clara |

Isso dá muitas combinações (2 corpos x 2 peles x vários cabelos). Cada sobrevivente deve ter uma aparência fixa, salva no jogo.

## 6. TAREFAS (cada IA faz UMA letra)

### A - Dinossauros: ligar os modelos prontos, ossos, animações, colisões, cores e comportamento
**MUDOU (v1.9):** o usuário conseguiu 67 modelos 3D prontos em `assets/modelos/` (tabela em `docs/MODELOS_3D.md`). **Não crie dinos do zero.** As instruções completas estão no README, seção "O QUE FAZER NA TAREFA A" (pendências 104 a 114). Resumo: ligar os modelos no jogo, ossos com nomes iguais, colisões simples, animações completas, comportamento realista (bater a cabeça na casa e ficar tonto), cores novas, voadores, aquáticos, cadastro das criaturas novas e versões leves para o celular.
Arquivos: `scripts/actors/creature.gd`, `scripts/voxel/voxel_animator.gd`, `scripts/core/data.gd`, `assets/modelos/*`, `tools/glb_orient.gd`.
Referência de aparência: `docs/referencias/fotos_dinos_ark_1-71.pdf` (compare o dino no jogo com a foto).

### B - Personagens, animações e mãos de verdade
Arquivos: `assets/characters/*`, `scripts/actors/human_rig.gd`, `scripts/actors/player.gd`, `scripts/bots/human_animator.gd`.
1. Troque o personagem do jogador, da Lúcia, do Caio e dos outros pelos modelos da seção 5, com a tabela de aparência. **Lúcia = corpo FEMININO.**
2. Ligue os cabelos de `cabelos_presos_na_cabeca/` ao esqueleto (mesmo `Skeleton3D`). Troque a textura da pele quando for clara.
3. **Animações (o pacote não traz nenhuma):**
   - Primeira opção: o mesmo autor (Quaternius) tem o pacote grátis "Universal Animation Library", feito para este esqueleto de 65 ossos. Procure em `quaternius.com`. Se achar, peça ao usuário para enviar o zip e coloque em `assets/characters/animacoes/`.
   - Se não for possível: crie as animações no Godot (`AnimationPlayer`/`AnimationLibrary`) girando os ossos do esqueleto, com curvas suaves, quadril e pernas acompanhando o braço (não só mover o braço).
   - Animações obrigatórias: parado (respirando), andar, correr, agachar e andar agachado, pular/cair/aterrissar, nadar parado e nadando, bater com a mão (socar/coletar), balançar machado, balançar picareta, comer, beber, puxar e atirar o arco, tomar dano, dormir/nocaute, morrer, montar em dino, construir/martelar, conversar (gesto), acenar, sentar.
   - O corpo inteiro se move junto (quadril, coluna, pernas, braços, cabeça).
4. **Mãos em 1ª pessoa:** use os braços e mãos do MESMO modelo. Mostre só braços/mãos (esconda cabeça e tronco da câmera, por exemplo com camada de visibilidade) e use as mesmas animações com a ferramenta presa no osso da mão (`hand_r`/`hand_l` ou similar). Dedos fecham no cabo.
5. **Vestir os personagens como no ARK** (imagens ref_01, ref_02, ref_05, ref_06, ref_07 e `docs/FALTANDO_ARK.md` seção 6): masculino com barba e roupa cáqui, feminino (Lúcia) com rabo de cavalo, top bege, calça cargo, botas; outros sobreviventes com armadura. O corpo do pacote vem com textura de super-herói: crie nova textura de corpo e/ou peças de roupa.
6. Pronto quando: em 3ª pessoa o personagem anda/corre/nada/bate com animação completa; em 1ª pessoa aparecem as mãos do personagem segurando a ferramenta certa; Lúcia aparece feminina.

### C - Mapa igual ao ARK
Arquivos: `scripts/world/world_gen.gd`, `scripts/world/caves.gd`, `tools/bake_island.gd`.
1. Abra o PDF de fotos e refaça a ilha com estes lugares (números de foto aproximados, confira no PDF): cachoeira grande com lago (2, 7, 21, 93, 126); sequoias vermelhas (13, 109, 130); bosque de árvores rosa/cerejeira (2, 7, 28, 31, 87); lagos azuis com rochas (19, 25, 99); vulcão com lava (32, 82, 116); desfiladeiros de colunas de basalto com rio de lava (43, 62, 63, 74, 90); planalto de rochas claras com cascatas e lago turquesa (22, 29, 120, 124); deserto de pedra laranja (88, 113); neve e gelo com cristais e costelas gigantes (14, 23, 94, 101, 112); castelos e pontes de pedra (35, 36, 53, 105, 111); torre de pedra no penhasco (16, 92, 114); ruínas cobertas de mato (95, 97, 98); aldeia de casas de madeira (40, 89); costa e praias (17, 20, 117).
2. Mapas de referência: fotos 54, 110 (Fjordur), 118 (The Island), 121 (os 4 mapas), 122, 123 (Valguero). Faça o formato geral da ilha parecido.
3. Cavernas de verdade (várias, com entrada visível e portal de volta): cristal azul de basalto (56, 61), gelo (52, 85), lava (43, 62), bioluminescente (34, 48, 55), labirinto de pedra (57 a 60), ninho de wyvern com ovos (65, 66), mina com trilhos (44).
4. Lugares secretos: mais e melhores que os 10 atuais, com tesouro e dicas.
5. Pronto quando: cada lugar da lista existe no mapa, dá para chegar andando/voando, e o README lista onde fica cada um.

### D - Texturas e otimização no celular
Arquivos: `scripts/world/terrain.gd`, `scripts/world/world_sky.gd`, `scripts/world/resource_field.gd`, `assets/textures/*`.
1. Aplique os materiais de `assets/textures/<Nome>/<Nome>_1K-JPG.tres` no jogo: Grass* no chão de grama; Ground*/Gravel* em terra e praia; Rock* nas rochas; Snow* na neve; Bark*/Wood* em troncos e madeira; Foliage*/LeafSet* nas folhas; PavingStones* em ruínas e estruturas; Moss* nas pedras úmidas; ScatteredLeaves* no chão da floresta.
2. Para celular: use só Color + Normal + Roughness. **Desligue AO e Displacement.** Reduza para 512 se pesar. Ative mipmaps.
3. Otimize (o usuário diz que está "muito mal otimizado"): menos triângulos, `MultiMesh` para mato e árvores, LOD por distância, sombras só na luz do sol e curtas, limite de dinossauros e bots por perto (os distantes "dormem"), menos luzes ao mesmo tempo, culling.
4. Mantenha a resolução automática da v1.4 e crie 3 a 4 níveis (Batata, Baixo, Médio, Alto) com números exatos no README. O usuário disse que o **Alto não está bonito** e que a **Batata deixa o jogo muito feio** e ela precisa rodar em celular com **1 GB de RAM**: a Batata tem que ser leve MAS ainda bonita (cores boas, silhuetas boas, névoa, luz simples). O Alto tem que ficar realmente bonito (texturas 1K, sombras suaves, névoa, céu, água com `assets/extras/stylized-water`, mais vegetação). Detalhes em `docs/FALTANDO_ARK.md` seção 3.
5. Pronto quando: terreno, árvores e rochas usam as texturas e o README explica o que foi cortado para ficar leve.

### E - Inteligência da Lúcia, do Caio e dos bots
Arquivo: `scripts/bots/bot_manager.gd` (e a parte do chat em `scripts/ui/hud.gd`).
1. **Lúcia:** consciência própria, nasce perdida e "burra" e evolui: pergunta onde está, descobre que está num jogo inspirado em ARK, pesquisa, aprende (machado, lança, casa, arco), doma um VOADOR (Pteranodonte ou Argentavis), faz cercado e SÓ DEPOIS vem procurar o jogador. Pensamentos muito variados (nunca iguais em sequência), ligados ao que acontece: fome, sede, vida, hora, chuva, bioma, dinos que vê. O chat salva TODOS os pensamentos com dia e hora. Só os pensamentos DELA aparecem.
2. **Conversa:** responde a QUALQUER assunto (afeto, piada, medo, comida, planos, perguntas soltas, até "quero ter filhos com você" na brincadeira). Nunca "te ouvi mas não entendi". Memória do que o jogador disse, afeto que cresce. Comandos de longe: "vem aqui logo", "espera", "segue", "doma", "constrói casa", "pega madeira".
3. **Caio:** igual em inteligência, mas os pensamentos NÃO aparecem. Ele vem atrás do jogador para formar TRIBO. Personalidade brincalhona.
4. **Todos os bots:** construir casas BONITAS, demolir quando não usarem mais, subir de nível e gastar pontos de atributo, fugir de dinos agressivos, beber água, caçar para comer, cozinhar, fabricar muita coisa, medo e coragem.
5. **Confirmar no celular:** o chat abre, mostra os pensamentos, dá para escrever e tocar nas mensagens prontas. O usuário disse que NÃO conseguia. Se falhar, descobra por quê (mundo antigo sem a Lúcia? campo de texto coberto? teclado do Android?).
6. Pronto quando: o README mostra exemplos reais de 30 pensamentos diferentes e de 15 conversas diferentes, e o chat funciona no celular.

### F - Online com amigos
Arquivos: `scripts/network/*`, botões em `scripts/ui/menu.gd`, `scripts/core/game_session.gd`.
1. Botão **"Criar sala"** (no PC, vira servidor e jogador) e **"Entrar"** (celular, digita o IP). Use o multiplayer do Godot (ENet, porta 7777).
2. Mostrar o IP da sala e uma ajuda curta: mesma rede Wi-Fi funciona direto; pela internet use **Tailscale** (grátis) ou **playit.gg**.
3. Sincronizar: jogadores (posição e animação), dinossauros, bots/Lúcia/Caio, construções, inventário de cada jogador. O mundo fica salvo no PC que criou a sala. O PC precisa ficar aberto para o mundo progredir.
4. Até 8 jogadores. Sem configuração difícil.
5. Pronto quando: dois jogos abertos (um criando, outro entrando) se enxergam e se movem juntos.

### G - Craftings, itens, HUD e feedback ao bater (parte ESQUECIDA)
Arquivos: `scripts/core/data.gd` (itens e receitas), `scripts/survival/*`, `scripts/ui/hud.gd`.
1. **Craftings:** a lista completa por prioridade está em `docs/FALTANDO_ARK.md` seção 4 e os ícones nas imagens de referência. Hoje 32 itens e 24 receitas. Adicione MUITO mais, como no ARK: ferramentas (machado e picareta de metal, foice, martelo, bússola, binóculo), armas (lança, espada, besta, funda), munição (flecha de pedra, de metal, narcótica), armaduras (couro, fibra, osso, metal), estruturas (fundação, parede, teto, porta, janela, escada, portão de madeira/pedra/metal), cercado, cama, baú, fornalha, forja, bancadas, selas por dino, comidas e poções (sopa, suco, ração, narcóticos). Cada um com ícone realista e custo.
2. **Feedback ao bater (o usuário disse que foi esquecido):** ao bater em árvore, pedra ou arbusto:
   - aviso à esquerda da tela, estilo ARK: "+9 Madeira" / "ADDED: 9x Flint" (foto 45 do PDF), que some em alguns segundos;
   - números verdes flutuando no ponto da batida (foto 45);
   - lascas, folhas ou poeira (partículas);
   - a árvore balança a cada batida e some quando acaba;
   - ao bater em dino: número de dano flutuante e barra de vida dele.
3. HUD estilo ARK: barras de vida, comida, água, estamina, peso; ícones de status; aviso "LEVEL-UP DISPONÍVEL" (fotos 69, 71); bússola/coordenadas (fotos 42, 87); barra de atalhos. Confira o que já existe e complete.
4. Pronto quando: bater numa árvore mostra o aviso, o número e as partículas, e há pelo menos o dobro de receitas.

### H - Interface (HUD e telas) igual ao ARK mobile
Arquivos: `scripts/ui/touch_controls.gd`, `scripts/ui/hud.gd`, `scripts/ui/menu.gd`, `scripts/ui/ui_kit.gd`. Referência: imagens de `docs/referencias/ui_e_personagens/` (a ref_07 é a mais limpa e boa para celular) e `docs/FALTANDO_ARK.md` seções 1 e 2.
Problemas que o usuário relatou (corrigir TODOS):
1. O HUD está **feio**: refazer no visual das imagens (painéis azul-escuros translúcidos, bordas finas azul-claras, ícones nítidos).
2. O botão **Usar** só aparece em algumas ocasiões: tem que aparecer **sempre**.
3. O botão **Pular** tem que ser **maior** (hoje raio 58; deixe bem grande e fácil para o polegar).
4. Os botões do ARK mobile **não são redondos**: trocar os botões de ação por retângulos arredondados com ícone (o analógico pode ficar redondo).
5. A **barra de itens** (atalhos) está no lugar errado: colocar embaixo no centro como nas referências, 10 slots numerados, sem ficar em cima do analógico nem dos botões, e editável no "Personalizar HUD".
6. Completar as telas do `docs/FALTANDO_ARK.md` seção 2 (inventário, fabricação com fila, "Você" com pontos de atributo, engramas, estrutura, domar, inventário da criatura, tribo, chat, missões, mapa, menus, roda de emotes, avisos). **Conferir antes** o que já existe.
7. Tudo tem que continuar funcionando com toque e leve no celular.
Pronto quando: o HUD no celular horizontal tem Usar sempre visível, Pular grande, botões arredondados (não circulares), barra de itens bem posicionada, e as telas principais parecem as das imagens.

## 7. Ordem sugerida
B, D e H primeiro (o jogo fica bonito, leve e com a interface certa), depois A e C. E, F e G podem ir em paralelo.

## 8. Problemas conhecidos
- A pasta `{scenes,scripts` no zip antigo é lixo (não está no repositório).
- `PrimalSurvival_v1.5.zip` na raiz é só cópia.
- Nunca medido o desempenho num celular de verdade.
- O usuário ainda não confirmou no celular: chat da Lúcia, ver através de objetos, trocar slots, personalizar HUD, analógico.

## 9. Andamento (cada IA atualiza a sua linha)
| Letra | Quem/quando | Feito | Falta / próximo passo |
|---|---|---|---|
| A | Claude, v1.9 | 67 modelos .glb colocados em `assets/modelos` + quadro reescrito (pendências 104 a 114) | Ligar os modelos no jogo (104), ossos, colisões, animações, comportamento, cores |
| B | Claude (celular), v2.4 | personagens do pacote no jogo (jogador, Lúcia, bots, menu), roupas, cabelos, mão com ferramenta | mãos em 1ª pessoa, pele no menu, animações próprias |
| C | Claude (celular), v4.7 EM ANDAMENTO (The Island: relevo/vulcão/rios feitos) | 4 ilhas + ilha central geradas das fotos (make_map.py), mapa assado ISL2, minimapa pronto, ilhas bloqueadas em amarelo, regiões/obeliscos/cavernas com lat/lon | neblina que revela andando, ilha secreta oculta no mapa, obeliscos no jogo, lat/lon na tela, regiões na tela de morte, mapa vazio no celular (NÃO FAZER: já é meu) |
| D | Claude (chat do GitHub), EM ANDAMENTO | otimização (dinos longe dormem, sombras), olhar só domados, sem nomes | quadro do README |
| E | Claude (chat do GitHub), EM ANDAMENTO | Lúcia branca/parada, domar tudo | quadro do README |
| F | - | - | - |
| G | Claude (chat do GitHub), EM ANDAMENTO | aviso ao bater, mais itens e receitas | ver quadro do README |
| H | Claude (chat do GitHub), EM ANDAMENTO | Usar sempre visível, Pular maior, botões arredondados, barra de itens | ver quadro do README |
| A (selas, água, ícones) | Claude (chat do GitHub), v3.2 | 32 selas por dino, 10 bichos de água, 5 criaturas novas, ícones feitos por nós, quadro revisado | Árvore que cai (152), Lúcia/Caio (154, 155), cores novas (110), ossos (105), combate (108/149) |
