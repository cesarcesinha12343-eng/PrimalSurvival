# O QUE FALTA NO JOGO PARA FICAR IGUAL AO ARK

Feito comparando o jogo (v1.5, código em `scripts/`) com o ARK: Survival Evolved e com as imagens de `docs/referencias/ui_e_personagens/`. O usuário disse: "o jogo não está igual, falta muita coisa do ARK". Esta é a lista. Quando uma linha diz **CONFERIR**, a IA da tarefa deve olhar o código antes de assumir que falta.

Quem faz cada parte: letras A a H do `HANDOFF.md`.

---

## 1. HUD e botões do celular (tarefa H) - problemas que o usuário relatou
Arquivos: `scripts/ui/touch_controls.gd` e `scripts/ui/hud.gd`.

1. **O HUD está feio.** Refazer com o visual das imagens de referência: painéis azul-escuros translúcidos, bordas finas azul-claras, ícones nítidos, fonte clara e limpa.
2. **Botão USAR só aparece em algumas ocasiões** (hoje ele some quando `use_visible` é falso; veja o `continue` em `_draw()` e em `_input`). O usuário quer que ele **apareça sempre** (pode ficar mais apagado quando não há nada para usar, mas visível e tocável).
3. **Botão PULAR tem que ser MAIOR.** Hoje o raio é 58 (`_btn["jump"].r`), igual aos outros e menor que o de atacar (80). Deixar bem grande (por exemplo raio 90 ou mais, escalável no "Personalizar HUD") e em posição fácil para o polegar direito.
4. **Os botões do ARK mobile NÃO são redondos.** Hoje tudo é desenhado com `draw_circle`/`draw_arc` (linhas ~181 a 190 de `touch_controls.gd`). Trocar os botões de ação por **retângulos arredondados** (cantos suaves, como o ARK mobile), com ícone dentro e o texto menor. O analógico pode continuar redondo.
5. **A barra de itens (atalhos) não está no lugar certo.** Hoje fica embaixo no centro com 500 px de largura (`_build_hotbar` em `hud.gd`, offset -90), e briga com os botões. Colocar como nas imagens de referência (ref_03 "Barra de atalhos e ícones de ação" e ref_01/ref_02 HUD): embaixo, centralizada, slots quadrados numerados 1 a 0, sem ficar por baixo do analógico nem dos botões. Conferir em tela de celular horizontal (ex.: 2400x1080 e 1280x720). Manter editável no "Personalizar HUD".
6. **Ícones de ação ao lado da barra:** Inventário, Mapa, Grupo/Tribo, Emotes, Opções (ref_03).
7. **Barras de status à direita** com ícones (saúde, estamina, comida, água, peso, oxigênio quando nada) como no HUD das imagens, mais ícones de status (frio, calor, veneno).
8. **Avisos na tela** como no ARK: "Você foi adicionado ao grupo!", "Você domou um Raptor!", "Nível aumentado!", "LEVEL-UP DISPONÍVEL" (ref_03 e fotos 69/71 do PDF).
9. **Roda de emotes** (ref_03).

## 2. Telas (UI) que o ARK tem (tarefa H)
Referência visual: as 8 imagens. A tela mais limpa e adequada para celular é a ref_07.
- **Inventário:** grade de itens com quantidade, busca, filtros, peso atual/máximo, abas Inventário / Fabricação / Cosméticos / Você, botão "Soltar tudo" e "Criar tudo" (ref_07).
- **Fabricação:** categorias (Todos, Estruturas, Armas, Ferramentas, Armaduras, Consumíveis, Recursos), descrição do engrama, ingredientes com quantidade (tem/precisa), botão Criar/Fabricar, **fila de fabricação** (ref_02, ref_07).
- **Você:** nome, nível, XP, **pontos de atributo para distribuir com botões "+"** em Saúde, Estamina, Oxigênio, Comida, Água, Peso, Dano corpo a corpo, Velocidade, Fortitude, Torpor (ref_07, ref_04). Slots de armadura ao lado do boneco.
- **Engramas:** tela com todos os engramas, que se desbloqueiam com pontos de engrama ao subir de nível (ref_01, ref_03).
- **Estrutura:** painel da estrutura (ex.: Fogueira: ligar/desligar fogo, proprietário, vida, inventário) (ref_04).
- **Domar:** painel com nome do dino, nível, barra de **Efetividade** e **Domesticação**, estado ("Inconsciente"), comida/narcótico, e depois a tela "Nomeie seu Raptor" (ref_03, ref_04).
- **Inventário da criatura** (nível, atributos com "+", itens, sela) (ref_06).
- **Tribo:** nome, membros, convidar, gerenciar, sair (ref_04, ref_06).
- **Chat** com várias linhas e campo de texto (ref_04). **Missões** (ref_04). **Estatísticas** (dias sobrevividos, tempo, nível, XP) (ref_04).
- **Mapa** com latitude/longitude e sua seta (ref_01, ref_04).
- **Menu principal:** Jogar, Criar mundo, Opções, Guia, Sair, com o logo do jogo. **Pausa:** Continuar, Opções, Guia, Sair. **Opções:** Áudio, Gráficos, Controles, Jogo (ref_03, ref_04, ref_07).
- CONFERIR quais destas telas já existem em `hud.gd` e `menu.gd` e completar as que faltam.

## 3. Gráficos (tarefa D)
O usuário disse: "o modo **Alto** não está muito bonito" e "o modo **Potato** deixa o jogo muito feio; preciso rodar com **1 GB de RAM**".
- **Batata (1 GB de RAM):** meta de rodar sem estourar memória: texturas pequenas (256 ou 512), sem sombras, distância de visão curta com névoa para esconder, poucos objetos (MultiMesh), mato bem reduzido, resolução menor, mas **sem ficar horroroso**: manter cores bonitas, silhuetas boas e luz simples. Não pode "só desligar tudo".
- **Alto:** o que dá para ter num celular bom: texturas 1K ambientCG aplicadas, sombras suaves do sol, névoa e céu bonitos, água com o shader de `assets/extras/stylized-water`, mais mato e árvores, bloom leve, folhas/grama balançando.
- Criar 3 a 4 níveis (Batata, Baixo, Médio, Alto) com os números exatos no README (resolução, sombras, distância, densidade, tamanho de textura).
- Medir memória no celular é impossível aqui: use contagem de texturas/malhas e tamanhos de arquivo e explique no README.

## 4. Itens e craftings (tarefa G)
Hoje o jogo tem só 32 itens e 24 receitas. O ARK tem centenas. Cobrir, **por ordem de prioridade**:

**Prioridade 1 (as primeiras horas do ARK):**
- Recursos: madeira, pedra, palha, fibra, sílex, couro, pele, carne crua, carne assada, carne seca, bagas (vermelha, azul, roxa, amarela, verde), ossos, carvão, pólvora, metal (minério e lingote), cristal, obsidiana, pérola, polímero, quitina, queratina, óleo.
- Ferramentas: picareta e machado de pedra e de metal, lança, arco, besta, espada, estilingue, clava, tocha, bússola, mapa, luneta/binóculo, cantil, serra/foice.
- Armaduras (capuz, peitoral, calça, botas, luvas) de **tecido, couro, fibra, pele, quitina, metal**.
- Estruturas de **palha, madeira, pedra e metal**: fundação, parede, batente de porta, porta, teto, telhado, rampa, escada, janela, portão, cerca, pilar, alçapão.
- Móveis e estações: fogueira, forja, bigorna/mesa de ferreiro, almofariz e pilão, bancada de química, panela de cozinhar, fabricador, caixa de armazenamento, cama, saco de dormir, tocha de chão, placa, bancada.
- Consumíveis: sopas, sucos, ração (kibble) para domar, narcóticos, estimulantes, remédio.
- Munição: flecha de pedra, de metal, **tranquilizante/narcótica**, flecha de fogo, virote de besta, dardos.
- Selas de cada dino que pode ser montado.
**Prioridade 2:** mais armas (rifle, pistola, escopeta), torretas, gerador, geladeira, canos de água, ovos e incubadora, selas de plataforma.
**Prioridade 3 (fim de jogo, opcional):** itens Tek, artefatos, troféus de chefe, cosméticos, itens de evento (Halloween, Natal), skins.
Cada item precisa de **ícone** (nas imagens ref_01 a ref_06 estão os ícones como devem ficar), nome em português, descrição e receita com custo.

## 5. Sistemas do ARK que podem estar faltando (CONFERIR cada um)
- Pontos de engrama ao subir de nível (nível máximo 105) e engramas bloqueados até desbloquear.
- Atributos do personagem e da criatura com pontos por nível.
- Níveis dos dinos selvagens e domesticados, ganho de nível ao domar (bônus de efetividade).
- Doma completa: efetividade, torpor, ração, narcótico, tempo; fila de comida.
- **Reprodução:** ovos, chocar, cruzar, "imprint" do filhote (CONFERIR se existe).
- Montaria com sela e controles de montaria (andar, correr, atacar, voar, descer).
- Tribo com membros, cargos e proteção das estruturas.
- Construção com encaixe (snap) entre fundação, parede e teto; estruturas com vida e dono.
- Cozinha e conservação de comida; fome, sede, temperatura (calor e frio), peso, estamina.
- Ciclo dia/noite, chuva, tempestade, temperatura por região.
- Caçadas e coleta com ferramenta certa (machado = madeira, picareta = pedra/metal).
- Caixas de suprimento, artefatos e chefes (opcional).
- Texto e dublagem: tudo em português.

## 6. Personagens (tarefa B) - como devem ficar
Referência: ref_01, ref_02, ref_05, ref_06, ref_07.
- **Masculino:** barba, cabelo escuro e comprido (ou curto), camiseta/túnica sem manga **bege/cáqui** com tiras de couro, **calça cargo cáqui**, faixas nos pulsos, botas.
- **Feminino (Lúcia):** cabelo castanho preso em rabo de cavalo, top bege amarrado, calça cargo cáqui, cinto, botas. Rosto e penteados variados (ref_07).
- **Outros sobreviventes:** com armadura de couro ou metal (ref_05, ref_06).
- O pacote `assets/characters` traz corpos, peles e cabelos, mas o corpo vem com a textura de "super-herói". É preciso **vestir** os personagens com essas roupas (nova textura de corpo e/ou peças de roupa) para ficarem como nas imagens. Rostos variados (5 retratos na ref_02).

## 7. Mapa (tarefa C)
- Ref_08: 4 regiões (The Island, Fjordur, Valguero, Ragnarok). O usuário quer o mapa do jogo **igual ao ARK**, com os lugares das fotos do PDF (cachoeiras, vulcão, lava, neve, castelos, torres, cavernas, segredos).
- Pensar a ilha com biomas dessas 4 regiões: floresta e vulcão (Island), neve e fiordes (Fjordur), montanhas e planalto verde (Valguero), deserto laranja com vulcão de lava (Ragnarok).

## 8. Dinossauros (tarefa A)
- Todos iguais ao ARK. Lista em `docs/ESPECIES.md`. Ícones de criaturas como em ref_01 e ref_05.
- Imagens "UI de criatura" (ref_02 e ref_06) mostram o painel de dano/status com nível e botão "+".
