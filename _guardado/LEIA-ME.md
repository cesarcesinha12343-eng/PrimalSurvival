# Pasta `_guardado` (o Godot IGNORA esta pasta por causa do arquivo `.gdignore`)

Coisas que NÃO são usadas pelo jogo agora e deixavam o projeto pesado (importar no Godot demorava muito).
Nada foi apagado: está tudo aqui. Para usar de novo, **mova só o que precisa** de volta (use `git mv`).

| O que | Onde | Para que serve | Quando trazer de volta |
|---|---|---|---|
| `textures/` (30 pacotes ambientCG, 157 MB) | `_guardado/textures/` | texturas do chão, rochas, neve, madeira (tarefa D, pendência 35) | traga SÓ os pacotes que for ligar no terreno (use os `*_1K-JPG_*`), um de cada vez |
| `modelos_sem_especie/` (17 modelos `.glb` que ainda não estão no `data.gd`: bichos de água, meganeura, pterodáctilo, wyverns, rinoceronte, ninho; 21 já voltaram para `assets/modelos/` na v2.1) | `_guardado/modelos_sem_especie/` | dinos e bichos novos que AINDA NÃO têm linha em `scripts/core/data.gd` | quando cadastrar a criatura (pendência 113), mova o `.glb` (e o `.glb.import`, se existir) para `assets/modelos/` |
| `PrimalSurvival_v1.5.zip` | `_guardado/` | cópia antiga do jogo (v1.5) | só se precisar voltar no tempo |

Também existe `docs/.gdignore`: as fotos de referência em `docs/referencias/` (85 MB) não são importadas pelo Godot.
