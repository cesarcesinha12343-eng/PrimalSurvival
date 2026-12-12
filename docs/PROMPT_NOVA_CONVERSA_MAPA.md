# PROMPT COMPLETO PARA UMA IA NOVA — TAREFA C (MAPA) — copie TUDO daqui para baixo

Você é uma IA nova neste projeto e NÃO sabe nada dele. Leia tudo antes de agir. O dono está cansado de coisa feia e de limite que acaba: seja econômico, objetivo, faça BEM FEITO e confira o resultado em FOTO do jogo antes de dizer que terminou.

## 1. O projeto
Jogo de sobrevivência estilo ARK para CELULAR, feito em Godot 4.3 (renderizador Compatibility), gráficos "bonitos mas MUITO otimizados" (meta: 90 FPS num celular de 90 Hz; nunca crashar). Idioma: português do Brasil, simples e curto. Repositório: https://github.com/cesarcesinha12343-eng/PrimalSurvival (branch `main`). O dono te dá um token do GitHub: use só para `git push`, NUNCA escreva o token em arquivo, README ou resposta.
Várias IAs trabalham ao mesmo tempo, cada uma numa letra (A dinos, B personagens, C mapa, D gráficos, E IA/Lúcia, F online, G itens/crafting, H interface). VOCÊ É A TAREFA C: só o mapa. Não mexa nas outras letras. Antes de qualquer coisa: `git pull --rebase`, leia o README.md (quadro de pendências, linhas com "| C |") e o HANDOFF.md. Ao terminar um bloco: teste, atualize o quadro (tire dos pendentes o que ficou 100%), `git add`, `git commit`, `git pull --rebase`, `git push`. Se der conflito no README, mantenha os DOIS lados.

## 2. Montar o ambiente (a conversa nova começa do zero)
- Godot 4.3: https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip (descompactar, `chmod +x`). Fotos do jogo sem tela: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tools/shot_game.tscn -- /tmp/foto.png alto 200 0 jogo X Z` (X Z = teletransporte em metros; troque `jogo` por `mapa` para foto da tela do mapa).
- Python com numpy, scipy, pillow, opencv (`pip install --break-system-packages numpy scipy pillow opencv-python-headless`).
- Teste do jogo: `godot --headless --path . res://tests/smoke_main.tscn --quit-after 1200` (deve imprimir "ok" nas 6 linhas, sem SCRIPT ERROR).
- Se aparecer "Identifier X not declared": é o cache local de classes; registre a nova `class_name` em `.godot/global_script_class_cache.cfg` (copie o formato das outras entradas).
- NUNCA espere o Godot "importar tudo": ele demora e trava. Para textura/arquivo novo, sempre tenha plano B (ler o PNG direto com `Image.load_from_file`).

## 3. Como o mundo funciona (isso já existe, não refaça)
- Mundo quadrado de 2920 m (`N`=1460 células de 2 m, `CHUNKS`=73) com 4 ilhas lado a lado + uma ilha central SECRETA: The Island (noroeste), Fjordur (nordeste), Valguero (sudoeste), Ragnarok (sudeste). Posições das caixas das ilhas em metros: veja `ISLAND_BOXES` em `scripts/world/world_gen.gd`.
- O terreno NÃO é desenhado à mão: é GERADO a partir das fotos de referência por um script e "assado" num arquivo:
  1. `cd tools/map_ref && python3 make_map.py composite_4_mapas.png /tmp/saida`  (lê as fotos em `tools/map_ref/refs/`, separa mar/terra e biomas por COR, cria relevo, zonas, cavernas, obeliscos, regiões de renascer, lat/lon, minimapa)
  2. `python3 patch_world_gen.py /tmp/saida/meta.json`  (escreve as constantes ZONES, SPAWN_XZ, ISLAND_BOXES, OBELISKS, REGIONS, CAVES_NAMED, GEO dentro de `world_gen.gd`)
  3. `godot --headless --path . --script res://tools/bake_world.gd -- /tmp/saida/island_base.raw`  (gera árvores/pedras e grava `assets/map/island.bin`)
  Depois: smoke test e foto. Os biomas são números: 0 mar, 1 praia, 2 floresta, 3 pântano, 4 planalto, 5 neve, 6 rochedo, 7 campo, 8 REDWOOD (sequoias gigantes), 9 vulcânico, 10 lava.
- Fotos de referência (em `tools/map_ref/refs/`): `the_island.jpg` (foto 1), `fjordur.jpg` (2), `valguero.jpg` (3). A Ragnarok usa `tools/map_ref/the_island_pergaminho.png` (o PERGAMINHO é da Ragnarok, apesar do nome do arquivo). `refs/caverna_atual.jpg` mostra como a caverna está hoje (errada). Classificadores: `classify_refs.py` (Island/Fjordur/Valguero) e `classify118.py` (Ragnarok).
- Lat/lon do ARK (0 a 100) já viram metros: `WorldGen.geo_of(x, z)` e a constante `GEO`. Posições reais de obeliscos/cavernas/regiões estão em `OBELISKS`, `CAVES_NAMED`, `REGIONS` (vieram de https://ark.wiki.gg/wiki/Obelisks e https://ark.wiki.gg/wiki/The_Island).
- Tela do mapa: `scripts/ui/hud.gd` função `draw_map`. Mostra o nome de cada ilha; ilhas ainda não visitadas ficam em AMARELO (`assets/map/mapa_trancado.png`); `world.unlocked_islands` é salvo no jogo.

## 4. TAREFA 1 (a mais importante): THE ISLAND IDÊNTICA AO ARK
O dono conhece a The Island de cor e vai comparar. Hoje o contorno e as manchas de bioma já seguem a foto 1, mas ainda falta muita coisa. Faça, nesta ordem, conferindo cada item em foto do jogo e na foto de referência:
A) MONTANHAS (hoje fracas). Na foto 1 (use lat/lon, 0 a 100): massa de NEVE grande no noroeste (lat 18, lon 23) e outra no norte-centro (lat 17, lon 51), neve menor (lat 33, lon 23) = "montanhas dos picos gelados"; montanha cinza dentro da neve noroeste (lat 24, lon 26); a montanha ao lado da Redwood, a oeste do centro (lat 41, lon 37) — tem uma CAVERNA; montanha cinza perto da neve norte (lat 20, lon 56); o VULCÃO no leste (lat 31, lon 84) — cone com cratera e lava; a montanha ao lado do vulcão (lat 33, lon 60) — tem caverna; montanha dentro da Redwood (lat 57, lon 48). Crie relevo de verdade: picos altos e inclinados, encostas, cume nevado acima de certa altura, cratera com lava no vulcão. O código do relevo está em `build_island()` (`make_map.py`).
B) REDWOOD NO MEIO: a bacia marrom/vermelha no CENTRO da ilha (lat 38 a 58, lon 23 a 53) mais a mata escura ao redor é a Redwood (bioma 8, árvores gigantes `redwood`). Já está marcada; confira se as árvores gigantes aparecem e se ficou denso mas leve.
C) RIO BONITO: um rio azul curva em volta do lado leste da Redwood (lat 47, lon 52) e há lagos/braços (lat 56, lon 28), (lat 24, lon 10), (lat 28, lon 29), (lat 11, lon 42). Hoje são só buracos de água. Faça rios com leito, margens de areia/pedra, desaguando no mar, e conferir que dá para nadar/atravessar.
D) ILHAS PEQUENAS: nordeste (lat 11, lon 90), sudeste (lat 90, lon 90), noroeste (lat 7, lon 5) e oeste (lat 18, lon 3). Duas delas são a Ilha dos HERBÍVOROS e a Ilha dos CARNÍVOROS do ARK: confirme qual é qual em https://ark.wiki.gg/wiki/The_Island e coloque nome na tela do mapa.
E) CAVERNAS = BURACO PARA BAIXO (NÃO é portal!). No ARK a caverna é uma entrada no chão/encosta por onde se desce para um túnel subterrâneo. Hoje o jogo teletransporta por um portal azul para uma sala com cristais rosa (veja `refs/caverna_atual.jpg`): isso está ERRADO. Leia `scripts/world/caves.gd`. Troque por: entrada visível no terreno (cratera/boca de caverna escura com pedras e degraus), descer andando/caindo para dentro (transição suave, sem portal brilhante), interior em túnel com paredes de pedra, caixas de suprimentos e saída por uma abertura/escada. Posições reais: `CAVES_NAMED`. Bichos de caverna, chefes e artefatos o dono coloca DEPOIS; deixe pontos de nascimento marcados.
F) OBELISCOS: 3 por mapa (vermelho, verde, azul) em `OBELISKS`. O jogo ainda tem um obelisco fixo antigo em (430,610): troque pelos novos, cada um com cor, e mostre no mapa.
G) NEBLINA DO MAPA: ao chegar numa ilha o NOME some; a ilha fica amarela e vai sendo revelada conforme o jogador anda (guarde os pontos descobertos no save). A ilha central é SECRETA: não aparece no mapa até ser descoberta.
H) LATITUDE/LONGITUDE na tela (use `geo_of`) e a lista `REGIONS` (Zona Sul/Norte/Leste/Oeste 1 a 3) na tela de morte e nas camas (a tela de morte é da tarefa H: só alimente a lista).
I) Gráficos: sem flores espalhadas (flores só em lugares específicos), pouca grama, árvores com textura de folha e tronco (existem em `_guardado/textures`; use só os `*_1K-JPG_Color.jpg` reduzidos para 512 px em `assets/texturas_chao/`), pedras bonitas. Tudo com plano B de carregamento.

## 5. TAREFA 2 (só depois da The Island estar aprovada pelo dono): as outras 3 ilhas
Cada uma deve ser reconhecível pela foto. Faça uma por vez, nesta ordem, igual à The Island (relevo, biomas, rios, cavernas em buraco, obeliscos):
- Fjordur (foto 2, desenhada à mão): TRÊS ilhas: uma grande ao norte (formato de triângulo/trapézio, floresta de pinheiros escuros no nordeste, montanhas cinza no noroeste, lagos), uma média no sudoeste (montanhas com neve, lago), uma pequena no sudeste (redemoinho/nuvens = reino de Asgard). Veja https://ark.wiki.gg/wiki/Fjordur.
- Valguero (foto 3): UMA grande massa de terra com um lago ENORME azul no centro (forma de "Y"), faixa de NEVE ao norte, cânions LARANJA a oeste/sudoeste, campos verde-oliva a leste, rio amarelo sul do lago. Veja https://ark.wiki.gg/wiki/Valguero.
- Ragnarok (pergaminho): neve branca no norte-centro, selva ao noroeste e ao nordeste, selva no sudoeste, deserto marrom enorme no centro/sudeste, vulcão e lago no meio. Veja https://ark.wiki.gg/wiki/Ragnarok.

## 6. Regras de ouro do dono (releia antes de entregar)
- MUITO OTIMIZADO: poucos objetos por chunk, nada de milhares de flores/gramas; o mundo abre em ~4 s; mire 90 FPS. Meça com `tests/test_load_time.tscn`.
- Nada de dinossauros de blocos/massinha; só os modelos .glb realistas (outra IA cuida).
- Não invente: compare com as fotos. Se algo não ficou igual, diga o que falta, não diga que "está pronto".
- Respostas curtas, português simples, sem enrolar. Se o seu limite estiver acabando, gere outro prompt DESTE tamanho para a próxima conversa.
