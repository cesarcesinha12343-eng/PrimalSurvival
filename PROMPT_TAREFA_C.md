# TAREFA C (MAPA): prompt para uma IA nova (copie tudo)

Você é uma IA nova e não conhece este projeto. Leia antes de agir. Seja econômico, faça bem feito e confira em FOTO do jogo antes de dizer que terminou. Respostas curtas, português simples.

## Projeto
Sobrevivência estilo ARK para CELULAR, Godot 4.3 (Compatibility), bonito e muito otimizado (meta 90 FPS, nunca travar).
Repositório: https://github.com/cesarcesinha12343-eng/PrimalSurvival (main). O dono dá um token do GitHub: use só no git push, nunca grave em arquivo ou resposta.
Várias IAs trabalham juntas (letras A a H). Você é a C: só o mapa. Pode haver outra IA C: faça `git pull --rebase` antes de cada bloco; conflito no README = manter os dois lados.

## Ambiente
Godot: https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip
Testes (um por comando, com timeout): `godot --headless --path . res://tests/smoke_main.tscn`, `test_caves_obelisks`, `test_cave_boss`, `test_load_time`.
Fotos: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tools/shot_tour.tscn -- /tmp/t "x,z,yaw"` (várias posições). Cavernas: `tools/shot_cave.tscn -- /tmp/c indice`.
"Identifier X not declared": registrar a class_name nova em `.godot/global_script_class_cache.cfg`.
Sem placa de vídeo o FPS das fotos não vale para o celular.

## Como o mapa é feito
`tools/map_ref/`: `make_map.py composite_4_mapas.png /tmp/out` -> `fjordur.py /tmp/out` -> `patch_world_gen.py /tmp/out/meta.json` -> `tools/bake_world.gd -- /tmp/out/island_base.raw`.
Cuidado: regerar tudo pode mudar o ponto de nascer e o mapa da tela; para mudar só árvores/pedras use `tools/rebake_res.gd`.
Fotos de referência: `docs/referencias/fotos_numeradas_1-130.pdf` (há fotos de várias ilhas misturadas: conferir de qual é cada uma; leia o HANDOFF.md e o README).
Cavernas: `scripts/world/cave_layout.gd` (labirinto natural) e `caves.gd`. Cachoeiras: `valguero_scenery.gd` (Valguero e The Island).

## Falta na The Island (o dono quer idêntica ao ARK)
1. O dono aprovar andando no celular (FPS dentro e fora das cavernas).
2. Cachoeiras mais bonitas (hoje são uma faixa lisa de água).
3. Montanhas: rocha e picos mais marcados vistos do chão; desfiladeiros de basalto e rio de lava.
4. Chão e neblina ainda deixam a imagem lavada; neve ainda lisa.
5. Aranha e Broodmãe: NÃO há modelo .glb (pedir ao dono; proibido bicho de blocos). Luta do chefe não existe; os artefatos `art_*` já existem.
6. Lugares secretos (itens 33 e 34 do README).

Depois: Fjordur (item 173), Valguero e Ragnarok, uma por vez.
