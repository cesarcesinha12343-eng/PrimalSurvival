# HANDOFF - PrimalSurvival (Godot)

> Leia este arquivo PRIMEIRO. Atualize ele a cada etapa pequena.

## Regras para o Claude
1. Clone o repositório e leia este arquivo antes de mexer em qualquer coisa.
2. Trabalhe em etapas pequenas. Ao terminar cada etapa, salve (commit) e envie (push) para o GitHub na hora.
3. Respostas curtas. Sem enrolar.
4. Só mexa em arquivos de texto (.gd, .tscn, .tres, .md). Não mexa em arquivos pesados sem eu pedir.
5. Antes de parar ou quando o limite estiver perto: atualize a seção "Andamento" abaixo e dê push.

## Sobre o jogo
- Jogo de sobrevivência estilo ARK, feito no Godot.
- Versão atual: v1.4

## Andamento
### Feito
- Projeto Godot v1.5 solto no repositório (pasta raiz tem project.godot)
- Texturas ambientCG 1K em assets/textures/<Nome>/ (30 materiais; cada pasta tem Color, NormalGL, Roughness, AO, Displacement e um .tres pronto de material)
- Extras em assets/extras/ (stylized-water = shader de água; ktx2 = texturas comprimidas)
- Referências em docs/referencias/ (fotos_numeradas_1-130.pdf = fotos de referência; world/ = mundo de referência no formato Minecraft, não é usado pelo jogo)

### Em andamento
- (nada registrado ainda)

### Próximo passo
- Aplicar as texturas no jogo (terreno, rochas, árvores, madeira) usando os .tres de assets/textures
- Trocar o personagem do jogador pelo do pacote Universal Base Characters (ainda NÃO está no repositório; o usuário precisa enviar)
- Cuidado: o jogo é para celular (Android). Texturas 1K com AO e Displacement podem pesar; desligue heightmap/AO se travar

## Problemas conhecidos
- (nenhum registrado ainda)

## Histórico (mais recente em cima)
- (cada Claude adiciona uma linha: o que fez)
