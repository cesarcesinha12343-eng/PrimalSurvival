# Modelos 3D dos dinos (pasta `assets/modelos/`)

O usuário conseguiu estes modelos prontos (arquivos `.glb`, uns 19 mil triângulos e textura colorida cada). **Não precisamos mais criar dinos do zero.** Cada arquivo foi renomeado para o ID do jogo (`scripts/core/data.gd`). Quando o nome original era diferente do nome do jogo, usamos o parecido (ex.: `kentrosaurus` virou `stegosaurus`, `tyrannosaurus-rex` virou `rex`, `velociraptor` virou `raptor`, `coelophysis` virou `compy`).

**O que os modelos TÊM:** formato bonito, textura colorida (cor, normal e rugosidade).
**O que os modelos NÃO TÊM:** ossos, animações e colisões. Isso é o trabalho da tarefa A (ver pendências 105 a 113 no README).

**Problemas já descobertos:**
- O `allosaurus.glb` veio com uma BASE REDONDA de exposição colada no corpo (mesma malha). Tem que cortar.
- Para onde cada modelo olha NÃO foi conferido em todos. Use `tools/glb_orient.gd` (tira foto de lado já girada; a cabeça deve ficar à direita) e escreva a tabela de giro aqui embaixo.
- O Godot demora uns 5 minutos para importar os 67 modelos (`godot --headless --path . --import`; rode de novo se parar; se faltar algum, apague `.godot/editor/filesystem_cache*`).
- 19 mil triângulos por dino pesa no celular: precisa de versões leves e LOD (pendência 114).
- Repetidos que foram ignorados: `microraptor_1`, `megatherium_1`, `titanoboa_1`. O STL do Argentavis (impressão 3D, sem cor) não entrou; o Argentavis continua o de código até alguém converter.

## Tabela (ID no jogo, arquivo original, situação)

| ID no jogo | Arquivo original | Situação |
|---|---|---|
| `allosaurus` | `allosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `ankylosaurus` | `ankylosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `baryonyx` | `baryonyx.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `basilosaurus` | `basilosaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `brachiosaurus` | `brachiosaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `brontosaurus` | `brontosaurus-dinosaur.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `carcharodontosaurus` | `carcharodontosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `carnotaurus` | `carnotaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `cave_bear` | `cave-bear.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `centrosaurus` | `centrosaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `ceratosaurus` | `ceratosaurus-dinosaur.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `compy` | `coelophysis.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `deinocheirus` | `deinocheirus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `deinonychus` | `deinonychus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `dilophosaur` | `dilophosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `diplodocus` | `diplodocus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `direwolf` | `dire-wolf.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `einiosaurus` | `einiosaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `elasmosaurus` | `elasmosaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `eoraptor` | `eoraptor.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `feathered_raptor` | `feathered-velociraptor.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `giganotosaurus` | `giganotosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `ground_sloth` | `giant-ground-sloth.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `helicoprion` | `helicoprion.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `ichthyosaurus` | `ichthyosaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `iguanodon` | `iguanodon.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `kosmoceratops` | `kosmoceratops.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `kronosaurus` | `kronosaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `liopleurodon` | `liopleurodon-marine-reptile.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `mamenchisaurus` | `mamenchisaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `mammoth` | `woolly-mammoth.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `meganeura` | `meganeura.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` | VOA |
| `megatherium` | `megatherium.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `microraptor` | `microraptor.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `mosasaurus` | `mosasaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `nigersaurus` | `nigersaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `ninho_ovos` | `dinosaur-egg-nest.glb` | OBJETO do jogo (ninho de ovos), não é bicho |
| `nodosaurus` | `nodosaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `ornitholestes` | `ornitholestes.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `pachyrhinosaurus` | `pachyrhinosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `paraceratherium` | `paraceratherium.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `parasaur` | `olorotitan.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `plesiosaurus` | `plesiosaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `pteranodon` | `pteranodon.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos | VOA |
| `pterodactyl` | `pterodactyl-flying-reptile.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` | VOA |
| `raptor` | `velociraptor.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `rex` | `tyrannosaurus-rex.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `sem_nome` | `model.glb` | DESCONHECIDO: o usuário não disse que bicho é (50 mil triângulos) |
| `shonisaurus` | `shonisaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `smilodon` | `saber-toothed-cat.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `spinosaurus` | `spinosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `stegosaurus` | `kentrosaurus-dinosaur.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `tapejara` | `tapejara.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos | VOA |
| `tarbosaurus` | `tarbosaurus.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `terror_bird` | `phorusrhacos-terror-bird.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `therizinosaur` | `therizinosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `titanoboa` | `titanoboa.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `titanosaur` | `alamosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `triceratops` | `chasmosaurus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `troodon` | `troodon.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `tylosaurus` | `tylosaurus.glb` | ÁGUA (nova, sem comportamento de nadar ainda) |
| `utahraptor` | `utahraptor-dinosaur.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |
| `woolly_rhino` | `woolly-rhinoceros.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` |
| `wyvern_ice` | `blue-ice-dragon.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos | VOA |
| `wyvern_light` | `wyvern-light.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` | VOA |
| `wyvern_poison` | `green-dragon.glb` | criatura NOVA: precisa de linha em `scripts/core/data.gd` | VOA |
| `yutyrannus` | `yutyrannus.glb` | já existia no jogo: o modelo novo SUBSTITUI o de blocos |

## Ferramentas
- `tools/glb_audit.gd`: mede e fotografa cada modelo (vista 3/4 com eixos coloridos: vermelho = +X, azul = +Z).
- `tools/glb_orient.gd`: chuta para onde cada um olha, gira e fotografa de lado.
- Exemplo: `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/glb_orient.gd -- /tmp/ori`

## Regra para dino NOVO
Se alguém precisar criar um dino que não está aqui, ele tem que ficar IGUAL a estes modelos: mesmo estilo realista, textura colorida, uns 19 mil triângulos, mesmas proporções e qualidade. Nada de bichinho de blocos.
