# PROMPT PARA NOVA CONVERSA — TAREFA C (MAPA) — copie tudo abaixo

Você vai continuar a TAREFA C (mapa) do jogo PrimalSurvival (Godot 4.3, celular, estilo ARK). Repositório: github.com/cesarcesinha12343-eng/PrimalSurvival (branch main). O dono vai te passar o token do GitHub (nunca o escreva em arquivos). Leia README.md (quadro de pendências, tarefa C) e HANDOFF.md ANTES de mexer, e NÃO refaça o que outras IAs (A, B, D, E, F, G, H) já fizeram. Responda curto, em português simples. Gaste pouco limite: não releia a conversa nem arquivos à toa.

## Ambiente (precisa refazer na conversa nova)
- Baixar Godot 4.3 linux (github releases) e `xvfb-run` para tirar fotos do jogo (`tools/shot_game.tscn`, `tools/shot_human.gd`...).
- Para o plano B de textura sem importar: o jogo lê PNG direto se o `.import` não tiver o arquivo importado.
- Se der erro "Identifier X not declared", é cache de classes local: registre as novas `class_name` em `.godot/global_script_class_cache.cfg`.

## O que JÁ FOI FEITO (mapa)
- Mundo de ~2920 m (`CHUNKS` 73) com 4 ilhas lado a lado + ilha central secreta: The Island (noroeste), Fjordur (nordeste), Valguero (sudoeste), Ragnarok (sudeste).
- Gerador: `tools/map_ref/make_map.py` (+ `classify_refs.py`, `classify118.py`, `patch_world_gen.py`). Fotos de referência em `tools/map_ref/refs/` (the_island.jpg, fjordur.jpg, valguero.jpg; Ragnarok = `the_island_pergaminho.png`, que na verdade é o pergaminho da RAGNAROK) e `caverna_atual.jpg` (como a caverna está hoje).
- Fluxo: `python3 make_map.py composite_4_mapas.png /tmp/saida` -> `python3 patch_world_gen.py /tmp/saida/meta.json` -> `godot --headless --path . --script res://tools/bake_world.gd -- /tmp/saida/island_base.raw` (grava `assets/map/island.bin`, formato ISL2). Gera também `assets/map/minimap.png` e `mapa_trancado.png`.
- `world_gen.gd` tem constantes geradas: ZONES, SPAWN_XZ, ISLAND_BOXES, SECRET_ISLE, OBELISKS, REGIONS (renascer), CAVES_NAMED, GEO (lat/lon) e `geo_of(x,z)`.
- Tela do mapa: nomes das ilhas; ilhas não visitadas em amarelo; `unlocked_islands` salvo no jogo. O mapa carrega a imagem com plano B (corrigido mapa vazio).
- The Island refeita a partir da foto 1: neve NO NOROESTE e no NORTE, bacia marrom no meio, montanhas cinza, praias, sequoias no sudoeste (elipse aproximada).

## O QUE FALTA (ordem de prioridade — o dono quer SÓ A THE ISLAND IDÊNTICA primeiro)
1. The Island igual ao ARK: montanhas bem visíveis (neve, vulcão central-norte, picos), RIO bonito (rios/lagos de verdade, hoje não existem), Ilha dos Herbívoros e Ilha dos Carnívoros (ilhotas do sul; conferir posições no ARK), Redwood no lugar certo, praias, pântano. Conferir em foto do jogo (`shot_game.tscn -- saida.png alto yaw 0 jogo X Z`).
2. CAVERNAS = BURACO PARA BAIXO (como no ARK, descer um buraco/entrada no chão para um túnel subterrâneo) e NÃO portal. Ver `tools/map_ref/refs/caverna_atual.jpg` (hoje é uma sala com cristais rosa por portal azul). Posições reais em `CAVES_NAMED`. Bichos, chefes e artefatos das cavernas o dono põe depois.
3. OBELISCOS (vermelho, verde, azul) em cada mapa nas posições do ARK (`OBELISKS` em world_gen.gd). O código antigo tem um obelisco fixo em (430,610): trocar pelos novos.
4. Neblina que revela a ilha conforme o jogador anda (quando chegar na ilha o NOME some e fica só amarelo, revelando andando). A ilha central é SECRETA: não aparece no mapa até ser descoberta.
5. Latitude/longitude na tela (`geo_of`), e ligar `REGIONS` (Zona Sul/Norte/Leste/Oeste 1-3) à tela de morte (a tela de morte é da tarefa H; só alimentar a lista) + camas.
6. Depois: Fjordur, Valguero, Ragnarok iguais às fotos; muito otimizado (mirar 90 FPS); texturas por bioma.

## Regras do dono
- Tudo muito otimizado; poucas flores/gramas; árvores com textura de verdade; modelos .glb dos dinos (nunca dinos de blocos).
- Ao terminar um bloco: testar (tests/smoke_main.tscn), atualizar o quadro no README (tire dos pendentes o que ficou 100%), commit e push. Se o limite estiver acabando, gerar outro prompt como este.
