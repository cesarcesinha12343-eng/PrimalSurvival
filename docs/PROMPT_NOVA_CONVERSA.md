# PROMPT PARA COMEÇAR UMA CONVERSA NOVA (copie e cole; troque o TOKEN)

Você vai ajudar a terminar um jogo de sobrevivência estilo ARK no Godot 4.3 para CELULAR (90 Hz). Repositório: https://github.com/cesarcesinha12343-eng/PrimalSurvival
Token (permissão de escrita, vale até jan/2027): COLE_O_TOKEN_AQUI. Nunca escreva o token em arquivo do repositório.
Clonar: git clone https://github.com/cesarcesinha12343-eng/PrimalSurvival.git
Salvar: git checkout -- assets; git add <seus arquivos>; git commit -m "..."; git pull --rebase; git push https://x-access-token:TOKEN@github.com/cesarcesinha12343-eng/PrimalSurvival.git main
(Depois de rodar o Godot, apague os .import novos que não são do repositório antes do pull: `git status --short | grep '^??' | grep '\.import$'`.)
SUA LETRA: ______ (A dinos | B personagens e corpo | C mapas (4 ilhas) | D gráficos e otimização | E IA da Lúcia e do Caio | F online | G itens, craftings, construções | H interface)
Leia SÓ: head -150 README.md (quadro) e a seção da sua letra em HANDOFF.md. Use grep/sed, nunca arquivos inteiros. Respostas curtas. Faça no mínimo 15 pendências por conversa; cada uma = código no GitHub + % no quadro + teste (tests/test_ext.tscn e tests/test_all.tscn devem dar RESULTADO: OK).
Para ver o jogo: xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/shot_fp2.tscn (variáveis SHOT=/tmp/x.png e PANEL=map|inv|craft|engrams|tribe|emote abrem uma tela). Godot 4.3: github.com/godotengine/godot-builds/releases (o primeiro --import demora; rode com timeout 285 e repita).

## EXIGÊNCIAS DO USUÁRIO (prioridade máxima; dezembro/2026)
1. Fazer BEM FEITO. Cada Claude corrige só o que é da sua letra (se não foi você, ignore).
2. Gastar pouco limite: não ler arquivos grandes, não repetir testes grandes, avisar quando o limite estiver acabando e entregar este prompt atualizado.
3. Animações de dinos (A/B): nada de "massinha". Boca abre e fecha, pescoço mexe, respirar sem esticar o corpo. Montar: animação de subir no dino e de montado (por dino); não ficar "voando" no ar. Usar os .glb novos com animação que o usuário enviou (t-rex corrida, allosaurus, ankylosaurus, giganotosaurus, mammoth, parasaurolophus, pteranodon, deinonychus, delta, tapejara, titanoboa, stego, triceratops) como referência e substituir os modelos antigos.
4. Gráficos (D): folhas com textura de folha, tronco com textura de tronco (hoje só uma cor); poucas flores (só em lugares específicos, algumas gramas sem flor); pedras bonitas; nada pesado. Meta: 90 FPS no celular do usuário (90 Hz), sem travar em 60; liberar até 120 FPS.
5. Itens com FOTO (ícone) em tudo: inventário, craft, engramas, construções, mochila, engrenagem. Nunca só o nome escrito.
6. HUD no estilo do ARK: saúde, estamina (símbolo de raio azul), peso (ícone de peso) etc. como SÍMBOLOS, não só barrinhas. Pesquisar o HUD real do ARK. O usuário vai mandar fotos de referência (colocar em docs/referencias/).
7. Item na mão certo (a clava aparece errada e fora da mão; vale para todos os itens).
8. Mapa de verdade igual ao ARK: abrir o mapa mostra a imagem do mapa; The Island reconhecível para andar e saber onde está; Fjordur, Valguero e Ragnarok com relevo, rios, biomas e dinos próprios (C). Fjordur é a prioridade de detalhe (dimensões e criaturas do ARK; usar só fotos do Fjordur).
9. Ao morrer: tela para escolher onde renascer. (Feito: praia, camas, perto de companheiro.)
10. Lúcia imparável (E): doma voador rápido (olha o céu, boleadeira, flecha narcótica/porrete, carne, sela, vai te procurar) e doma também outros bichos; muitas falas, humor, fica brava se repetir. XP mais fácil. (Feito em grande parte.)
11. Construções do ARK funcionais com os níveis do ARK (G). Catálogo meta 474 itens (hoje 530).
12. Selas ficam com outra IA.

## O QUE JÁ ESTÁ FEITO (E, H, G; ver seções v4.6, v6, v7 no fim do README)
Ícones Mapa/Tribo/Emotes/Opções, roda de emotes, tela Tribo, inventário com busca/filtros, abas Engramas e Craft em páginas com busca (antes travavam 10 a 20 s), painel da estrutura (fogueira acender/apagar), mansões do Caio, cozinha dos bots, comandos de longe, respostas livres e humor da Lúcia, ciclo de doma da Lúcia, boleadeira (jogador e Lúcia), catálogo funcional (munição por arma, recursos raros com fonte), construções do ARK (janela, vão, portal/portão de dino, pilar, rampa, escada, corrimão, espinhos, lampião, tanque, canteiro, forja, torreta), árvore derrubada não duplica mais, mão/braço em primeira pessoa visíveis, escolher onde renascer.
## O QUE FALTA (E, H, G)
H: ícones de estamina/peso/vida como no ARK (aguardando fotos), conferir tudo no celular. G: modelos 3D próprios dos itens novos, item certo na mão, peças de construção restantes (portão grande, escada espiral, teto triangular...). E: confiança/fuga/defesa da base da Lúcia e do Caio. Fjordur (C) ainda não começou.
