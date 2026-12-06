# HANDOFF - PrimalSurvival (Godot, jogo estilo ARK para CELULAR)

> LEIA ESTE ARQUIVO INTEIRO ANTES DE MEXER EM QUALQUER COISA.
> Versão atual do jogo: **v1.5**. A próxima é a **v1.6**.

## 1. Quem é o usuário e como trabalhar com ele
- Joga e testa **no celular (Android)**, não no PC. Tudo precisa funcionar com toque.
- Usa contas **grátis** do Claude e o limite acaba rápido. Por isso vocês são várias IAs, cada uma com UMA tarefa (seção 6).
- Quer **respostas curtas**, "sem enrolação", e quer ver o resultado. Não gaste limite com testes gigantes nem com conversa.
- Quer terminar o jogo **até a próxima semana**.
- Pediu várias vezes "melhore MUITO, não pouco". Faça o trabalho completo da sua tarefa, não uma versão tímida.
- NÃO desfaça nem troque coisas que já estão boas (veja "Regras de ouro").

## 2. Regras de ouro
1. **Salve (commit + push) a cada etapa pequena.** O limite pode cortar você a qualquer momento. O que não foi enviado se perde.
2. **Registre tudo no README.md.** Ao terminar cada etapa, adicione no FIM do `README.md` uma seção nova (`## v1.6`, `## v1.7`...) no mesmo estilo das anteriores, contando o que você fez, em português simples. O usuário lê o README para saber o que cada IA fez.
3. **Atualize este HANDOFF.md** (seção 7 "Andamento") antes de parar ou quando sentir o limite chegando.
4. **Mexa só nos arquivos da sua tarefa** (seção 6). Se precisar tocar num arquivo de outra tarefa, faça uma mudança mínima e avise no README. Antes de enviar, rode `git pull --rebase` para não apagar o trabalho dos outros.
5. **NUNCA escreva o token (chave) do GitHub em nenhum arquivo do repositório.** O repositório é público; o GitHub apaga a chave sozinho se ela aparecer aqui. O usuário te passa o token na conversa.
6. **Avatar do jogador:** o usuário vai mandar um modelo de personagem (veja seção 5). Use ESSE modelo. Não refaça, não troque por um modelo seu e não deforme. Não faça animações ruins em cima dele.
7. **Mãos em 1ª pessoa:** têm que ser as mãos/braços **do personagem de verdade** (do mesmo modelo do avatar), não mãos separadas e esquisitas. Não volte para a mão antiga.
8. **Dinossauros** têm que ficar **iguais aos do ARK** (cor, proporção, asas, bico, crista, tamanho). Sem blocos.
9. Respostas ao usuário: curtas, em português, sem termos difíceis (ele não é programador).
10. Só teste o que for necessário (um teste rápido da sua parte). Nada de rodar tudo toda hora.

## 3. Como começar (instalar, abrir, rodar)
1. **Baixar o projeto:** `git clone https://github.com/cesarcesinha12343-eng/PrimalSurvival.git` (o usuário passa o token na conversa para você poder dar push).
   - Para dar push: `git push https://x-access-token:TOKEN@github.com/cesarcesinha12343-eng/PrimalSurvival.git main` (troque TOKEN; não grave o token em arquivo).
   - Configure: `git config user.name "Claude"` e `git config user.email "claude@users.noreply.github.com"`.
2. **Instalar o Godot** (se tiver terminal e internet): baixe o Godot 4.3 ou 4.7.2 (versão linux x86_64) em `github.com/godotengine/godot-builds/releases`, descompacte e use em modo `--headless`.
   - Importar: `godot --headless --path . --import`
   - Testes rápidos que já existem (pasta `tests/`): `godot --headless --path . res://tests/smoke_main.tscn` e `res://tests/test_all.tscn`.
3. **Se você não tem terminal:** edite os arquivos de texto (`.gd`, `.tscn`, `.md`) e entregue-os INTEIROS para o usuário subir. Diga exatamente em qual pasta cada arquivo vai.
4. **O usuário abre assim:** baixa o zip do GitHub (Code > Download ZIP), extrai, no Godot clica em Importar > `project.godot` > Executar (F5). Na primeira vez o Godot demora importando as texturas.
5. **Pesquise** quando precisar (se tiver busca na internet): ARK Wiki (`ark.wiki.gg`) para aparência dos dinos, mapas e lugares do ARK; documentação do Godot (`docs.godotengine.org`).

## 4. Estado atual do jogo (v1.5)
Estrutura:
- `scripts/core/` dados (`data.gd`: espécies, itens, receitas), sessão do jogo
- `scripts/world/` terreno, geração da ilha, cavernas, céu, recursos
- `scripts/actors/` jogador, criaturas, esqueleto humano
- `scripts/bots/` sobreviventes (Lúcia, Caio e outros), animação humana
- `scripts/voxel/` modelos e malhas suaves dos dinos/props (pré-calculados em `assets/voxel`)
- `scripts/ui/` HUD, menu, controles de toque
- `scripts/survival/` inventário e atributos
- `scripts/save/` salvar, mundos e backups
- `scripts/network/` rede (está só um esqueleto, sem multiplayer funcionando)
- `tools/` geradores (ilha, ícones, malhas). `tests/` testes automáticos.
- `assets/textures/` 30 materiais ambientCG 1K (cada pasta tem `.tres` pronto). **Ainda NÃO aplicados no jogo.**
- `assets/extras/` água estilizada (shader) e texturas `ktx2`.
- `docs/referencias/fotos_numeradas_1-130.pdf` fotos de referência do ARK. `docs/referencias/world/` é um mundo de Minecraft, não é usado pelo jogo.

Já existe (veja o README para o histórico completo): chão suave, árvores/pedras suaves, HUD com mochila e personalizar HUD, trocar itens de slot, mapa como item, arco/flecha/doma/cercado, 52 espécies, mãos com dedos, cavernas com sala subterrânea e 10 segredos, Lúcia (pensamentos, pesquisa, chat, histórico salvo), Caio, bots que constroem casas/fogem/caçam/sobem de nível, mundos e backups, resolução automática, voadores refeitos (v1.5), ícones realistas (v1.5).

## 5. O que FALTA (pedidos do usuário que ainda não ficaram bons)
**Visual / animação**
- Dinossauros ainda feios e "blocky". **Nunca foram comparados com o ARK**: fazer uma folha com cada espécie lado a lado com a referência e refazer. Voadores primeiro.
- Animações dos dinos fracas (andar, correr, voar, nadar, atacar, dormir, comer). Animações do personagem fracas ("só mexe o braço"): precisa animação completa de corpo inteiro.
- **Avatar novo:** o usuário vai enviar um modelo grátis (formato `.glb`, `.gltf` ou `.fbx`). Ele deve ficar em `assets/characters/` (se ainda não estiver lá, peça ao usuário). Usar o modelo como está, com animações reais (parado, andar, correr, nadar, pegar, bater, comer, arco, montar).
- **Mãos em 1ª pessoa de verdade:** braços e mãos do mesmo modelo, segurando ferramentas direito (cabo na mão, lâmina para frente, arco na esquerda).
- **Texturas do ambientCG** ainda não aplicadas (terreno, rochas, neve, madeira, folhas, etc.). Cuidado com o peso no celular: pode desligar AO/Displacement.

**Mapa**
- O mapa NÃO foi refeito parecido com o ARK. O usuário quer lugares iguais aos das fotos: cachoeiras, floresta de sequoias, árvores rosa/cerejeira, lagos azuis, vulcão com lava, desfiladeiros de colunas de basalto, neve e gelo, desertos, castelos e torres de pedra, ruínas, cavernas (de cristal, de gelo, de lava, bioluminescentes, labirinto), as torres/obeliscos no céu.
- Mais cavernas e lugares secretos de verdade (hoje são só uma sala + 10 tesouros).
- Fotos de mapa: 54, 110 (Fjordur), 118 (Island), 121 (4 mapas), 122, 123 (Valguero). Cavernas: ~43-44, 47-50, 52, 55-61, 63-64, 85. Basalto/lava: ~43, 62-63, 74, 90. Cachoeiras: ~2, 6-7, 21, 29, 81, 93, 126. Castelos/torres: ~16, 35-36, 53, 92, 111. Neve: ~14, 23, 30, 39, 78, 94, 101, 106, 112, 119, 129. Deserto: ~88, 113. (Os números são aproximados: abra o PDF e confira.)

**Jogabilidade**
- Faltam MUITOS craftings (hoje: 32 itens, 24 receitas). Adicionar tudo que o ARK tem no começo/meio do jogo (armas, armaduras, estruturas, selas, comidas, poções, bancadas, fornalha, etc.) com ícones.
- Confirmar no celular o que a v1.0 disse ter feito: trocar slots, personalizar HUD, ver através de objetos (corrigido?), chat da Lúcia (corrigido na v1.1).

**Inteligência (o usuário pediu "muito, muito mais inteligente")**
- Lúcia e Caio hoje usam frases escritas à mão. Aumentar muito: mais variedade, memória, personalidade que evolui, reagir ao que o jogador diz, objetivos próprios, planejamento (domar voador, cercado, casa bonita, tribo).
- **Caio:** NPC exclusivo, "muito muito inteligente", vem atrás do jogador para formar tribo. Os pensamentos dele **NÃO aparecem** (só os da Lúcia aparecem no Chat).
- Bots em geral: casas bonitas, demolir quando não usar mais, subir nível e gastar pontos, fugir de agressivos, beber água, caçar para comer, fabricar muita coisa.

**Online (nada feito ainda)**
- Pedido: o usuário abre o jogo no **PC** (Godot), aperta **"Criar sala"**, e os amigos entram pelo **celular** com **"Entrar"**. O jogo no PC precisa ficar aberto para o mundo progredir. Sem host difícil.
- Opções: mesma rede Wi-Fi (sem configurar); pela internet com Tailscale (grátis) ou playit.gg. Usar o multiplayer do Godot (ENet). Sincronizar jogadores, dinos e sobreviventes.

**Técnico**
- Desempenho no celular **nunca foi medido**. Otimizar mais (menos triângulos, menos luzes/sombras, LOD, culling, limitar quantidade de dinos por perto).
- Backups de mundo ficam em `user://saves/backups` (somem se desinstalar o app).
- Ao exportar APK, incluir `*.vxm,*.bin,*.vsm` nos filtros de arquivos não-recurso (veja README).

## 6. Divisão de tarefas (uma IA por letra)
Cada IA pega UMA letra. Não misture.

| Letra | Tarefa | Arquivos principais |
|---|---|---|
| **A** | Dinossauros iguais ao ARK (forma, cor, olhos) + animações dos dinos | `scripts/voxel/*`, `assets/voxel/*`, `tools/bake_smooth.gd`, `scripts/actors/creature.gd` |
| **B** | Avatar novo + animações do personagem + mãos de verdade em 1ª pessoa | `assets/characters/*`, `scripts/actors/human_rig.gd`, `scripts/actors/player.gd`, `scripts/bots/human_animator.gd` |
| **C** | Mapa igual ao ARK: lugares das fotos, cavernas, segredos | `scripts/world/world_gen.gd`, `scripts/world/caves.gd`, `tools/bake_island.gd` |
| **D** | Texturas ambientCG no jogo + desempenho/otimização no celular | `scripts/world/terrain.gd`, `world_sky.gd`, `resource_field.gd`, `assets/textures/*`, resolução automática |
| **E** | Inteligência da Lúcia e do Caio e dos bots + chat | `scripts/bots/bot_manager.gd` (+ trecho do chat em `scripts/ui/hud.gd`) |
| **F** | Multiplayer: "Criar sala" no PC, "Entrar" no celular | `scripts/network/*`, botões em `scripts/ui/menu.gd`, `scripts/core/game_session.gd` |
| **G** | Muitos craftings/itens novos + ícones + UI da mochila | `scripts/core/data.gd` (itens e receitas), `scripts/survival/*`, `scripts/ui/hud.gd` |

Cuidado: `data.gd` é usado por A (espécies) e G (itens/receitas); `hud.gd` por E e G. Faça mudanças pequenas e rode `git pull --rebase` antes de cada push.

## 7. Andamento (cada IA atualiza a sua linha)
| Letra | Quem/quando | Feito | Falta / próximo passo |
|---|---|---|---|
| A | - | - | - |
| B | - | - | - |
| C | - | - | - |
| D | - | - | - |
| E | - | - | - |
| F | - | - | - |
| G | - | - | - |

## 8. Problemas conhecidos
- Tem uma pasta de lixo no zip antigo chamada `{scenes,scripts` (não está no repositório; ignore).
- O arquivo `PrimalSurvival_v1.5.zip` na raiz do repositório é só uma cópia; pode ignorar.
- O usuário ainda não confirmou no celular: chat da Lúcia, ver através de objetos, trocar slots, personalizar HUD.
