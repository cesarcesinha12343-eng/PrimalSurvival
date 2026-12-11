# PROMPT PARA CONTINUAR (copie tudo e cole numa conversa nova do Claude)

Você vai continuar o jogo **PrimalSurvival** (sobrevivência estilo ARK feito em Godot 4.3, para CELULAR, repositório `https://github.com/cesarcesinha12343-eng/PrimalSurvival`, projeto Godot = `project.godot` na RAIZ). O usuário joga no celular com conta grátis, responde só em português simples, está decepcionado com bugs e quer o jogo pronto este mês. Ele pediu: respostas CURTAS, terminar cada item até 100% (não deixar em 50% ou 75%), e quando o seu limite estiver acabando, gerar outro prompt como este.

## Regras que não podem ser quebradas
1. Baixe a versão mais nova do repositório ANTES de mexer e envie com merge seguro (`git merge-file` com base/mais nova/sua). Outras IAs trabalham ao mesmo tempo; nunca sobrescreva arquivo de outra tarefa.
2. A chave do GitHub fica só na sessão. NUNCA escreva a chave em arquivo do repositório.
3. Leia `README.md` (quadro de pendências, diário) e `HANDOFF.md` (quem faz o quê) antes de começar. Marque no README o que fizer e tire das pendências.
4. Confira cada coisa DE VERDADE (teste em `tests/`, captura com `tools/shot_*.gd` sob `xvfb-run`) antes de dizer que está pronto. Se não conseguiu conferir, diga.
5. Itens do mapa (4 ilhas) são de outra IA. Se algo não é seu, ignore.
6. Modelos 3D prontos do usuário estão em `assets/modelos/*.glb` (não crie dinos do zero; dino novo tem que ficar igual a esses).

## O que já foi feito por este Claude (chat do GitHub), v2.5 a v4.3
- Selas: 32 selas, uma por bicho montável (item, receita, engrama, ícone, visual; encaixam medindo o lombo: `GlbModel.saddle_fit`).
- 10 bichos de água (zona `MAR`, nadam em água funda; `tests/test_water`), mais pterodáctilo, meganeura, rinoceronte lanoso, wyvern de veneno e de luz.
- Só dinos realistas (`tests/test_legacy`), ícones de itens feitos por nós (`tools/make_icons.gd`), modo BATATA no menu, USAR abre o mapa, Caio não vem atrás do jogador.
- Voadores .glb dobram as asas ao pousar (`fold` em `glb_anim.gd`); 5 modelos que olhavam de lado foram virados (`YAW_FIX` em `glb_model.gd`; ferramenta `tools/shot_orient.gd`).
- Barras de status no canto superior direito com ícones azuis (`st_*.png`).
- v4.3: o jogador NÃO flutua mais ao montar (assento = quadris), animação de subir no bicho e de cavalgar.

## O que ainda falta (pelo que o usuário reclamou; confira no README se alguém já fez)
- Animações de ataque e de respirar dos dinos .glb esticam como massinha (deformação no shader `glb_anim.gd`): trocar por abrir/fechar a boca, mexer o pescoço, sem esticar. O usuário vai mandar modelos novos COM animação pronta para estudar e substituir.
- Árvore duplica ao cair (uma em pé, uma no chão); folhas e tronco sem textura (cor única); flores demais deixam pesado: só em lugares específicos.
- Aba Gramas/Craftar demora 10 a 20 s para abrir/aprender: otimizar. Liberar 90/120 FPS (o celular dele tem 90 Hz).
- Ícones de itens, construções, mochila e engrenagem aparecendo; mapa abre vazio (precisa da imagem do mapa); tela de escolher onde nascer ao morrer; HUD igual ao ARK (pesquisar na internet como é).
- Clava e itens na mão certa; mão em primeira pessoa; animações de ataque do personagem; Lúcia/Caio construindo mansões e domando tudo (Spino com boleadeira, ptero, argentavis, thylacoleo) aprendendo com os erros.
- Cores novas e ossos nos dinos, comportamento realista (dino bate a cabeça na casa e fica tonto).
