# PROMPT PARA NOVA CONVERSA (cole isto em uma conversa nova)

Você vai continuar o jogo **PrimalSurvival** (Godot 4.3, celular, estilo ARK) do usuário Danilo (brasileiro, joga no celular, plano grátis, quer respostas CURTAS em português e fica muito frustrado quando o limite acaba rápido).
Repositório: `cesarcesinha12343-eng/PrimalSurvival`. NUNCA escreva token em arquivo. Faça `git pull --rebase origin main` antes de `git push origin HEAD:main`. Leia primeiro `README.md` (quadro de pendências no topo), `HANDOFF.md` e este arquivo. Cada IA tem uma letra (A dinos, B personagens, C mapa, D texturas/otimização/gráficos, E IA da Lúcia/Caio/bots, F online, G itens/crafting, H interface). Só mexa na sua letra. Registre o que fez no FIM do README (nova seção de versão) e mova itens 100% para "✅ CONCLUÍDO".

## ECONOMIZE LIMITE (muito importante)
- Não leia arquivos enormes inteiros; use grep e leia só o trecho. Não rode o teste completo toda hora.
- Se perceber que o limite está acabando, gere um novo prompt como este e entregue ao usuário.
- Depois de criar um `class_name` novo é preciso rodar `godot --headless --path . --import` antes de testar.
- Testes: `godot --headless --path . res://tests/smoke_main.tscn` e `res://tests/test_ui.tscn` (devem imprimir `RESULTADO: OK`). Capturas: `xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/shot_game.tscn -- /tmp/x.png alto 0 0` e `tools/shot_all.tscn` (folha com todos os dinos), `tools/shot_combat.tscn`.

## EXIGÊNCIAS DO USUÁRIO (resumo do que ele reclamou; faça BEM FEITO, prazo: até o fim do mês)
1. **Mão em primeira pessoa não aparece**; item na mão (clava etc.) é segurado errado. Vale para todos os itens.
2. **Montar no dino**: precisa de animação de subir e montar em CADA dino; hoje o jogador fica "voando" no céu.
3. **Animações de ataque** estavam esticando a cabeça como massinha/slime e a boca esticava. Quer abrir/fechar a boca, mexer o pescoço de forma digna. **Sem esticar modelo glb.** Respiração que estica o dino: remover (feito). O usuário vai mandar NOVOS modelos de dinos COM ANIMAÇÃO PRONTA (ex.: T-Rex novo, substitui o antigo): use-os de referência e aplique nos outros; remova os antigos duplicados.
4. **Gráficos/texturas**: folhas e tronco estavam de uma cor só (corrigido: no celular o .jpg cru não existe, carregar com `load()`); confirmar no celular. Árvore cortada duplicava (corrigido). **Flores/gramas demais pesam**: só em lugares específicos (flores já 4x mais raras). Quer pedra bonita, tudo com textura, sem animação bugada.
5. **HUD igual ao ARK**: saúde = coração/ícone, peso = ícone de peso, estamina = RAIO azul, etc., NÃO barrinhas. **Pesquise na internet como é o HUD do ARK antes.** O usuário vai mandar fotos de referência para uma pasta (use-as).
6. **Fotos (ícones) em todos os itens** (picareta com a foto da picareta, não o texto "Pica…"). Hoje só ~96 ícones para ~640 itens; mochila, engrenagem e construções sem foto. Gerar ícones a partir dos modelos 3D.
7. **Desempenho**: inventário/Engramas/Craftar demoravam 10–20 s para abrir/aprender. Meta: 90 FPS (celular 90 Hz; teto de FPS já é 120). Otimizar de verdade.
8. **Mapa**: tem que ser reconhecível (Island), a tela do mapa mostra a IMAGEM do mapa (hoje abre vazia), ao morrer escolher onde renascer, ver Redwood e outros lugares com dinos diferentes (hoje sempre os mesmos). (Letra C.)
9. Itens estilo ARK: ~474 itens (hoje ~640 contando selas/ovos), todos com nível para liberar na aba Craftar, modelo 3D realista na mão e foto 2D no inventário.
10. Quando morre o dino, corpo machucado com sangue no chão e dá para bater e colher carne/couro (feito, verificar).
11. Não fazer o visual de outono (item 144 foi removido).

## O QUE JÁ FOI FEITO (para não refazer)
Veja as seções v3.3 a v7.1 no fim do README: texturas comprimidas, resolução adaptativa, água, props texturizados, animações de combate/correr, 481+ itens com níveis, estruturas de pedra/metal, estamina rebalanceada, reprodução com ovos, colisão dos dinos, efeitos (poeira/fogo/gelo/sangue), colher corpo, nível 105, folha de contato de dinos.

## PENDÊNCIAS NOVAS (já no quadro): 158 a 169. Comece pelas de maior dor: 164 (travamento), 165/168/169 (ícones e HUD), 166 (mão), 159 (montar), 158/160 (animação de verdade).
